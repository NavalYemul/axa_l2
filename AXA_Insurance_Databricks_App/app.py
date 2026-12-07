import os
import pandas as pd
import plotly.express as px
import streamlit as st
from databricks import sql
from databricks.sdk.core import Config

st.set_page_config(page_title="AXA Insurance Analytics", page_icon="📊", layout="wide")
V = {
    "policy": "dev.naval_analytics.mv_policy_performance",
    "claims": "dev.naval_analytics.mv_claims_performance",
    "payments": "dev.naval_analytics.mv_payment_performance",
    "customer": "dev.naval_analytics.mv_customer_360",
}
st.markdown("""
<style>
.block-container{padding-top:1.4rem;padding-bottom:2rem}
[data-testid=stMetric]{background:#f4f7fb;border:1px solid #e2e9f2;padding:13px 15px;border-radius:11px}
.axa-title{font-size:2rem;font-weight:800;color:#123b70}
.axa-sub{color:#60748a;margin-top:-8px}
</style>""", unsafe_allow_html=True)


def connect():
    wid = os.getenv("DATABRICKS_WAREHOUSE_ID")
    if not wid:
        raise RuntimeError("Add a SQL Warehouse app resource with key 'sql-warehouse'.")
    cfg = Config()
    host = (cfg.host or "").replace("https://", "").replace("http://", "").rstrip("/")
    if not host:
        raise RuntimeError("Databricks workspace host is unavailable.")
    return sql.connect(server_hostname=host,
                       http_path=f"/sql/1.0/warehouses/{wid}",
                       credentials_provider=lambda: cfg.authenticate,
                       _use_arrow_native_complex_types=False)


@st.cache_data(ttl=300, show_spinner=False)
def query(sql_text):
    with connect() as conn:
        with conn.cursor() as cur:
            cur.execute(sql_text)
            if cur.description is None:
                return pd.DataFrame()
            return cur.fetchall_arrow().to_pandas()


def val(df, col):
    if df.empty or col not in df or pd.isna(df.iloc[0][col]):
        return None
    return df.iloc[0][col]


def metric(label, value, fmt=",.0f"):
    if value is None:
        st.metric(label, "—")
    else:
        try:
            st.metric(label, format(float(value), fmt))
        except (ValueError, TypeError):
            st.metric(label, str(value))


def overview():
    st.subheader("Executive Overview")
    p = query(f"""SELECT MEASURE(total_policy_count) total_policies,
        MEASURE(active_policy_count) active_policies,
        MEASURE(total_annual_premium) annual_premium FROM {V['policy']}""")
    c = query(f"""SELECT MEASURE(total_claim_count) total_claims,
        MEASURE(total_claim_amount) claim_amount,
        MEASURE(total_approved_amount) approved_amount,
        MEASURE(claim_approval_ratio) approval_ratio FROM {V['claims']}""")
    pay = query(f"""SELECT MEASURE(total_payment_count) total_payments,
        MEASURE(total_payment_amount) payment_amount FROM {V['payments']}""")
    a,b,d = st.columns(3)
    with a: metric("Total Policies", val(p,"total_policies"))
    with b: metric("Active Policies", val(p,"active_policies"))
    with d: metric("Annual Premium", val(p,"annual_premium"), ",.2f")
    a,b,d,e = st.columns(4)
    with a: metric("Total Claims", val(c,"total_claims"))
    with b: metric("Claim Amount", val(c,"claim_amount"), ",.2f")
    with d: metric("Approved Amount", val(c,"approved_amount"), ",.2f")
    with e:
        r=val(c,"approval_ratio")
        metric("Claim Approval Ratio", None if r is None else r*100, ".1f")
    a,b = st.columns(2)
    with a: metric("Total Payments", val(pay,"total_payments"))
    with b: metric("Payment Amount", val(pay,"payment_amount"), ",.2f")
    st.caption("All KPIs are evaluated from the governed Unity Catalog Metric Views.")


def policy_page():
    st.subheader("Policy Performance")
    k=query(f"""SELECT MEASURE(total_policy_count) policies,
      MEASURE(active_policy_count) active,
      MEASURE(total_annual_premium) premium,
      MEASURE(average_annual_premium) avg_premium,
      MEASURE(total_coverage_amount) coverage FROM {V['policy']}""")
    cols=st.columns(5)
    for col,(label,key,fmt) in zip(cols,[("Policies","policies",",.0f"),("Active","active",",.0f"),("Annual Premium","premium",",.2f"),("Avg Premium","avg_premium",",.2f"),("Coverage","coverage",",.2f")]):
        with col: metric(label,val(k,key),fmt)
    prod=query(f"""SELECT product_name, MEASURE(total_policy_count) policies,
      MEASURE(total_annual_premium) premium FROM {V['policy']} GROUP BY product_name ORDER BY premium DESC""")
    status=query(f"""SELECT policy_status, MEASURE(total_policy_count) policies
      FROM {V['policy']} GROUP BY policy_status ORDER BY policies DESC""")
    seg=query(f"""SELECT customer_segment, MEASURE(total_annual_premium) premium
      FROM {V['policy']} GROUP BY customer_segment ORDER BY premium DESC""")
    a,b=st.columns(2)
    with a:
        st.markdown("**Annual Premium by Product**")
        if not prod.empty: st.plotly_chart(px.bar(prod,x="product_name",y="premium",text_auto=".2s"),use_container_width=True)
    with b:
        st.markdown("**Policy Count by Status**")
        if not status.empty: st.plotly_chart(px.pie(status,names="policy_status",values="policies",hole=.5),use_container_width=True)
    st.markdown("**Annual Premium by Customer Segment**")
    if not seg.empty: st.plotly_chart(px.bar(seg,x="customer_segment",y="premium",text_auto=".2s"),use_container_width=True)
    with st.expander("Product summary data"): st.dataframe(prod,use_container_width=True,hide_index=True)


def claims_page():
    st.subheader("Claims Analytics")
    k=query(f"""SELECT MEASURE(total_claim_count) claims,
      MEASURE(total_claim_amount) claimed,
      MEASURE(total_approved_amount) approved,
      MEASURE(claim_approval_ratio) ratio,
      MEASURE(fraud_claim_count) fraud FROM {V['claims']}""")
    cols=st.columns(5)
    for col,(label,key,fmt) in zip(cols,[("Claims","claims",",.0f"),("Claim Amount","claimed",",.2f"),("Approved","approved",",.2f"),("Approval Ratio","ratio",".1%"),("Fraud Claims","fraud",",.0f")]):
        with col: metric(label,val(k,key),fmt)
    typ=query(f"""SELECT claim_type, MEASURE(total_claim_count) claims,
      MEASURE(total_claim_amount) claimed, MEASURE(total_approved_amount) approved
      FROM {V['claims']} GROUP BY claim_type ORDER BY claimed DESC""")
    status=query(f"""SELECT claim_status, MEASURE(total_claim_count) claims
      FROM {V['claims']} GROUP BY claim_status ORDER BY claims DESC""")
    a,b=st.columns(2)
    with a:
        st.markdown("**Claimed vs Approved Amount by Type**")
        if not typ.empty: st.plotly_chart(px.bar(typ,x="claim_type",y=["claimed","approved"],barmode="group"),use_container_width=True)
    with b:
        st.markdown("**Claims by Status**")
        if not status.empty: st.plotly_chart(px.bar(status,x="claim_status",y="claims",text_auto=True),use_container_width=True)
    with st.expander("Claim type data"): st.dataframe(typ,use_container_width=True,hide_index=True)


def payments_page():
    st.subheader("Payment Analytics")
    k=query(f"""SELECT MEASURE(total_payment_count) payments,
      MEASURE(total_payment_amount) amount,
      MEASURE(average_payment_amount) average_payment,
      MEASURE(distinct_claims_paid) claims_paid,
      MEASURE(distinct_policies_paid) policies_paid FROM {V['payments']}""")
    cols=st.columns(5)
    for col,(label,key,fmt) in zip(cols,[("Payments","payments",",.0f"),("Payment Amount","amount",",.2f"),("Average Payment","average_payment",",.2f"),("Claims with Payments","claims_paid",",.0f"),("Policies with Payments","policies_paid",",.0f")]):
        with col: metric(label,val(k,key),fmt)
    method=query(f"""SELECT payment_method, MEASURE(total_payment_count) payments,
      MEASURE(total_payment_amount) amount FROM {V['payments']} GROUP BY payment_method ORDER BY amount DESC""")
    status=query(f"""SELECT payment_status, MEASURE(total_payment_count) payments,
      MEASURE(total_payment_amount) amount FROM {V['payments']} GROUP BY payment_status ORDER BY payments DESC""")
    a,b=st.columns(2)
    with a:
        st.markdown("**Payment Amount by Method**")
        if not method.empty: st.plotly_chart(px.bar(method,x="payment_method",y="amount",text_auto=".2s"),use_container_width=True)
    with b:
        st.markdown("**Payments by Status**")
        if not status.empty: st.plotly_chart(px.pie(status,names="payment_status",values="payments",hole=.5),use_container_width=True)
    with st.expander("Payment status data"): st.dataframe(status,use_container_width=True,hide_index=True)


def customer_page():
    st.subheader("Customer 360")
    k=query(f"""SELECT MEASURE(total_customer_count) customers,
      MEASURE(total_policy_count) policies,
      MEASURE(total_annual_premium) premium,
      MEASURE(total_claim_count) claims,
      MEASURE(total_payment_amount) payments FROM {V['customer']}""")
    cols=st.columns(5)
    for col,(label,key,fmt) in zip(cols,[("Customers","customers",",.0f"),("Policies","policies",",.0f"),("Annual Premium","premium",",.2f"),("Claims","claims",",.0f"),("Payment Amount","payments",",.2f")]):
        with col: metric(label,val(k,key),fmt)
    seg=query(f"""SELECT customer_segment, MEASURE(total_customer_count) customers,
      MEASURE(total_annual_premium) premium FROM {V['customer']} GROUP BY customer_segment ORDER BY premium DESC""")
    state=query(f"""SELECT state, MEASURE(total_customer_count) customers
      FROM {V['customer']} GROUP BY state ORDER BY customers DESC""")
    top=query(f"""SELECT customer_id, customer_name, customer_segment,
      MEASURE(total_policy_count) policies, MEASURE(total_annual_premium) premium,
      MEASURE(total_claim_count) claims, MEASURE(total_payment_amount) payment_amount
      FROM {V['customer']} GROUP BY customer_id, customer_name, customer_segment
      ORDER BY premium DESC LIMIT 25""")
    a,b=st.columns(2)
    with a:
        st.markdown("**Customers by Segment**")
        if not seg.empty: st.plotly_chart(px.bar(seg,x="customer_segment",y="customers",text_auto=True),use_container_width=True)
    with b:
        st.markdown("**Customers by State**")
        if not state.empty: st.plotly_chart(px.bar(state,x="state",y="customers",text_auto=True),use_container_width=True)
    st.markdown("**Top 25 Customers by Annual Premium**")
    if not top.empty: st.dataframe(top,use_container_width=True,hide_index=True)


def main():
    st.markdown('<div class="axa-title">AXA Insurance Analytics</div>',unsafe_allow_html=True)
    st.markdown('<div class="axa-sub">Executive performance dashboard · Governed by Unity Catalog Metric Views</div>',unsafe_allow_html=True)
    with st.sidebar:
        st.markdown("### AXA | Analytics")
        page=st.radio("Dashboard",["Executive Overview","Policy Performance","Claims Analytics","Payment Analytics","Customer 360"],label_visibility="collapsed")
        st.divider()
        st.caption("Metric views: dev.naval_analytics")
        if st.button("Refresh data",use_container_width=True):
            st.cache_data.clear(); st.rerun()
        st.caption("Cached for 5 minutes")
    try:
        {"Executive Overview":overview,"Policy Performance":policy_page,"Claims Analytics":claims_page,"Payment Analytics":payments_page,"Customer 360":customer_page}[page]()
    except Exception as exc:
        st.error("Dashboard query failed. Check metric-view definitions and app permissions.")
        st.exception(exc)
        st.info("The app service principal needs CAN USE on the SQL warehouse, plus USE CATALOG, USE SCHEMA and SELECT access to the four metric views.")

if __name__ == "__main__":
    main()

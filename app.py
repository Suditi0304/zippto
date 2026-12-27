import streamlit as st
import pandas as pd

st.set_page_config(page_title="Zippto Night Owl | Business Review", page_icon="🌙", layout="wide")
st.title("🌙 Zippto Night Owl — Business Performance")
st.caption("Analysis window: launch on 28 Sep 2026 through the latest delivered order in the supplied dataset. Currency: INR.")

metrics = [
    ("Clean delivered orders", "316,981"),
    ("Night order share", "16.89%"),
    ("Night contribution / order", "−₹24.36"),
    ("Day contribution / order", "+₹94.88"),
    ("Night repeat rate", "85.72%"),
    ("Free-delivery lift", "+14.85%"),
]
cols = st.columns(3)
for i, (label, value) in enumerate(metrics):
    cols[i % 3].metric(label, value)

st.header("Night vs day")
comparison = pd.DataFrame({
    "Metric": ["Average order value (₹)", "On-time delivery (%)", "Refund rate (%)", "Contribution per order (₹)"],
    "Night": [475.08, 80.31, 2.72, -24.36],
    "Day": [575.30, 66.58, 1.81, 94.88],
})
st.dataframe(comparison, use_container_width=True, hide_index=True)
st.bar_chart(comparison.set_index("Metric")[["Night", "Day"]])

st.header("Net GMV by city since launch")
city = pd.DataFrame({
    "City": ["Bengaluru", "Mumbai", "Gurugram", "Hyderabad"],
    "Net GMV (₹)": [32123771.74, 29164027.49, 17017372.66, 16815852.52],
    "Night contribution per order (₹)": [-15.863978, -23.779932, -64.692630, -65.930247],
})
st.dataframe(city, use_container_width=True, hide_index=True)
st.bar_chart(city.set_index("City")[["Net GMV (₹)"]])
st.subheader("Night contribution per order by city")
st.bar_chart(city.set_index("City")[["Night contribution per order (₹)"]])

st.header("Experiment: free delivery")
experiment = pd.DataFrame({
    "Group": ["Control", "Free delivery"],
    "Assigned users": [20902, 21098],
    "Night orders": [13589, 15754],
    "Night orders per assigned user": [0.650129, 0.746706],
})
st.dataframe(experiment, use_container_width=True, hide_index=True)
st.info("Free-delivery group shows +14.85% descriptive lift in night orders per assigned user. Statistical significance and causal interpretation have not been established in this report.")

st.header("Executive takeaway")
st.markdown("""
**Night delivery is showing signs of habit formation, but its current unit economics are unattractive.**
Night customers repeat, and delivery timeliness is stronger than daytime; however, lower AOV, higher refunds and night operating costs result in negative contribution margin.
""")
st.markdown("**Recommended action:** preserve the service while testing targeted changes to order density, rider scheduling, store-night footprint, minimum basket size and refund drivers. Prioritise Hyderabad for a city-level operating review.")
st.caption("Source: Zippto Night Owl v1.1 supplied dataset. Figures are from the cleaned analysis workbook.")

import streamlit as st
import pandas as pd
import numpy as np
import joblib
import os

# Set page config
st.set_page_config(page_title="Credit Score Predictor", layout="wide")

st.title("💳 Credit Score Prediction System")
st.write("Interactive tool to predict credit scores based on personal, credit, and financial data")

# Load models
@st.cache_resource
def load_models():
    rf_model = joblib.load('models/random_forest_credit.pkl')
    scaler = joblib.load('models/scaler.pkl')
    label_encoders = joblib.load('models/label_encoders.pkl')
    return rf_model, scaler, label_encoders

try:
    rf_model, scaler, label_encoders = load_models()
except:
    st.error("❌ Models not found. Please run the notebook first to train the models.")
    st.stop()

# Create three columns for input
col1, col2, col3 = st.columns(3)

# Column 1: Personal & Account Information
with col1:
    st.subheader("👤 Personal Information")
    age = st.slider("Age", 18, 80, 35)
    num_bank_accounts = st.slider("Number of Bank Accounts", 0, 10, 2)
    num_credit_cards = st.slider("Number of Credit Cards", 0, 10, 2)
    credit_history_months = st.slider("Credit History (Months)", 0, 600, 120)

# Column 2: Credit Information
with col2:
    st.subheader("📊 Credit Information")
    annual_income = st.number_input("Annual Income ($)", 10000, 500000, 60000, step=1000)
    interest_rate = st.slider("Interest Rate (%)", 0.0, 30.0, 8.5, step=0.5)
    num_of_loans = st.slider("Number of Loans", 0, 10, 2)
    credit_utilization = st.slider("Credit Utilization Ratio (%)", 0.0, 100.0, 35.0, step=1.0)
    credit_mix = st.selectbox("Credit Mix", ["Standard", "Good", "Poor"])

# Column 3: Financial Metrics
with col3:
    st.subheader("💰 Financial Metrics")
    monthly_salary = st.number_input("Monthly Salary ($)", 1000, 50000, 5000, step=100)
    total_emi = st.number_input("Total EMI per Month ($)", 0, 10000, 500, step=50)
    outstanding_debt = st.number_input("Outstanding Debt ($)", 0, 100000, 10000, step=100)
    monthly_balance = st.number_input("Monthly Balance ($)", -50000, 100000, 5000, step=100)
    num_delayed_payments = st.slider("Number of Delayed Payments", 0, 30, 0)
    payment_min_amount = st.selectbox("Pays Minimum Amount", ["Yes", "No"])

# ============================================================================
# Feature Engineering
# ============================================================================
debt_to_income = outstanding_debt / (annual_income + 1)
emi_burden = total_emi / (monthly_salary + 1)
savings_rate = (monthly_salary - total_emi) / (monthly_salary + 1)
financial_stress = debt_to_income * interest_rate
credit_activity = num_of_loans + num_credit_cards

# ============================================================================
# Prepare prediction input
# ============================================================================
# All features in order (from training)
feature_data = {
    'Age': age,
    'Num_Bank_Accounts': num_bank_accounts,
    'Num_Credit_Card': num_credit_cards,
    'Interest_Rate': interest_rate,
    'Num_of_Loan': num_of_loans,
    'Delay_from_due_date': 0,
    'Num_of_Delayed_Payment': num_delayed_payments,
    'Num_Credit_Inquiries': 2,
    'Credit_Mix_encoded': label_encoders['Credit_Mix'].transform([credit_mix])[0],
    'Outstanding_Debt': outstanding_debt,
    'Credit_Utilization_Ratio': credit_utilization / 100.0,
    'Credit_History_Months': credit_history_months,
    'Payment_of_Min_Amount_encoded': label_encoders['Payment_of_Min_Amount'].transform([payment_min_amount])[0],
    'Total_EMI_per_month': total_emi,
    'Payment_Behaviour_encoded': 0,
    'Monthly_Balance': monthly_balance,
    'Annual_Income': annual_income,
    'Monthly_Inhand_Salary': monthly_salary,
    'Debt_to_Income': debt_to_income,
    'EMI_Burden': emi_burden,
    'Savings_Rate': savings_rate,
    'Financial_Stress': financial_stress,
    'Credit_Activity': credit_activity
}

# Create feature vector in correct order
feature_cols = [
    'Age', 'Num_Bank_Accounts', 'Num_Credit_Card', 'Interest_Rate', 'Num_of_Loan',
    'Delay_from_due_date', 'Num_of_Delayed_Payment', 'Num_Credit_Inquiries',
    'Credit_Mix_encoded', 'Outstanding_Debt', 'Credit_Utilization_Ratio',
    'Credit_History_Months', 'Payment_of_Min_Amount_encoded', 'Total_EMI_per_month',
    'Payment_Behaviour_encoded', 'Monthly_Balance', 'Annual_Income', 'Monthly_Inhand_Salary',
    'Debt_to_Income', 'EMI_Burden', 'Savings_Rate', 'Financial_Stress', 'Credit_Activity'
]

X_input = np.array([[feature_data.get(col, 0) for col in feature_cols]])

# ============================================================================
# Make Prediction
# ============================================================================
st.divider()

if st.button("🔮 Predict Credit Score", use_container_width=True):
    try:
        # Predict
        prediction = rf_model.predict(X_input)[0]
        probabilities = rf_model.predict_proba(X_input)[0]

        # Get credit score class names
        credit_score_classes = label_encoders['Credit_Score'].classes_

        predicted_score = credit_score_classes[prediction]

        # Display prediction
        st.success(f"### Predicted Credit Score: **{predicted_score.upper()}**")

        # Display probabilities
        st.subheader("📈 Confidence Scores")
        prob_df = pd.DataFrame({
            'Credit Score': credit_score_classes,
            'Probability (%)': probabilities * 100
        }).sort_values('Probability (%)', ascending=False)

        st.dataframe(prob_df, use_container_width=True)

        # Display computed indicators
        st.subheader("🎯 Computed Financial Indicators")

        col_ind1, col_ind2, col_ind3 = st.columns(3)
        with col_ind1:
            st.metric("Debt-to-Income Ratio", f"{debt_to_income:.3f}",
                     "⚠️ High" if debt_to_income > 0.5 else "✅ Healthy")
        with col_ind2:
            st.metric("EMI Burden", f"{emi_burden:.3f}",
                     "⚠️ High" if emi_burden > 0.4 else "✅ Healthy")
        with col_ind3:
            st.metric("Savings Rate", f"{savings_rate:.3f}",
                     "✅ Good" if savings_rate > 0.2 else "⚠️ Low")

        col_ind4, col_ind5, col_ind6 = st.columns(3)
        with col_ind4:
            st.metric("Financial Stress Index", f"{financial_stress:.3f}",
                     "⚠️ High" if financial_stress > 0.15 else "✅ Moderate")
        with col_ind5:
            st.metric("Credit Activity Score", f"{credit_activity}",
                     "📊 Active" if credit_activity > 2 else "📊 Low")
        with col_ind6:
            st.metric("Risk Assessment", "🚨 HIGH RISK" if num_delayed_payments > 5 else "✅ Low Risk",
                     "Multiple delayed payments" if num_delayed_payments > 5 else "No major issues")

        # Business Advice
        st.subheader("💡 Personalized Recommendations")

        advice = []

        if predicted_score == 'Good':
            advice.append("✅ **Excellent Financial Health**: Maintain current payment discipline and credit utilization patterns.")
            advice.append("💰 Consider refinancing opportunities to lower your interest rates.")
        elif predicted_score == 'Standard':
            advice.append("⚠️ **Moderate Credit Health**: Focus on reducing outstanding debt and increasing savings.")
            advice.append("📊 Monitor credit utilization—keep it below 30% for optimal scores.")
        else:  # Poor
            advice.append("🚨 **Poor Credit Health**: Immediate action recommended.")
            advice.append("🎯 Priority Actions: Reduce debt, increase minimum payments, and address delayed payments.")

        if debt_to_income > 0.5:
            advice.append("💳 Your debt-to-income ratio is high. Consider debt consolidation or increased income.")

        if emi_burden > 0.4:
            advice.append("📉 EMI burden is elevated. Evaluate loan restructuring options.")

        if savings_rate < 0.1:
            advice.append("💾 Build an emergency fund—aim to save 20-30% of monthly income.")

        if num_delayed_payments > 0:
            advice.append("⏰ Focus on paying all bills on time—payment history is crucial for credit scores.")

        for rec in advice:
            st.write(rec)

        # Display input summary
        with st.expander("📋 View Input Summary"):
            summary_df = pd.DataFrame({
                'Metric': ['Age', 'Annual Income', 'Monthly Salary', 'Interest Rate', 'Outstanding Debt',
                          'Credit Utilization', 'Credit History (Months)', 'Delayed Payments',
                          'Bank Accounts', 'Credit Cards', 'Total Loans', 'Monthly Balance'],
                'Value': [f"{age} years", f"${annual_income:,}", f"${monthly_salary:,}",
                         f"{interest_rate}%", f"${outstanding_debt:,}",
                         f"{credit_utilization:.1f}%", f"{credit_history_months} months",
                         f"{num_delayed_payments}", f"{num_bank_accounts}",
                         f"{num_credit_cards}", f"{num_of_loans}", f"${monthly_balance:,}"]
            })
            st.dataframe(summary_df, use_container_width=True)

    except Exception as e:
        st.error(f"❌ Prediction Error: {str(e)}")

st.divider()
st.caption("🔒 Privacy Notice: Input data is processed locally and not stored.")

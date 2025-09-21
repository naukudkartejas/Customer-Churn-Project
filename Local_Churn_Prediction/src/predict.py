import joblib
import pandas as pd

MODEL_PATH = "models/churn_model.pkl"

def predict(sample: dict):
    # Load model
    model = joblib.load(MODEL_PATH)

    # Convert sample dict → DataFrame
    df = pd.DataFrame([sample])

    # One-hot encoding (align with training columns)
    df = pd.get_dummies(df)
    
    # Align with model input columns
    model_df = pd.read_csv("data/processed/processed.csv")
    columns = model_df.drop("Churn_Yes", axis=1).columns
    df = df.reindex(columns=columns, fill_value=0)

    pred = model.predict(df)[0]
    return "Churn" if pred == 1 else "Not Churn"

if __name__ == "__main__":
    test_sample = {
        "gender": "Male",
    "SeniorCitizen": 0,
    "Partner": "Yes",
    "Dependents": "Yes",
    "tenure": 60,                        # 5 years (long-term customer)
    "PhoneService": "Yes",
    "MonthlyCharges": 30.5,              # relatively low
    "TotalCharges": 1800.0,              # accumulated payments
    "InternetService": "DSL",
    "Contract": "Two year",              # stable long contract
    "PaymentMethod": "Credit card (automatic)"  # reliable payment
    }
    print("Prediction:", predict(test_sample))

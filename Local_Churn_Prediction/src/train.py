import joblib
from sklearn.model_selection import train_test_split
from sklearn.linear_model import LogisticRegression
from preprocess import load_data, clean_data, save_processed_data

RAW_PATH = "data/raw/Telco-Customer-Churn.csv"
PROCESSED_PATH = "data/processed/processed.csv"
MODEL_PATH = "models/churn_model.pkl"

def train():
    # Load & preprocess
    df = load_data(RAW_PATH)
    df = clean_data(df)
    save_processed_data(df, PROCESSED_PATH)

    # Split
    X = df.drop("Churn_Yes", axis=1)
    y = df["Churn_Yes"]
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )

    # Train model
    model = LogisticRegression(max_iter=1000)
    model.fit(X_train, y_train)

    # Save
    joblib.dump(model, MODEL_PATH)
    print(f"✅ Model trained and saved at {MODEL_PATH}")

if __name__ == "__main__":
    train()

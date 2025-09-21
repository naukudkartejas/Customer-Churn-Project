import joblib
import pandas as pd
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix

PROCESSED_PATH = "data/processed/processed.csv"
MODEL_PATH = "models/churn_model.pkl"

def evaluate():
    df = pd.read_csv(PROCESSED_PATH)

    X = df.drop("Churn_Yes", axis=1)
    y = df["Churn_Yes"]

    model = joblib.load(MODEL_PATH)

    y_pred = model.predict(X)

    print("✅ Model Evaluation")
    print("Accuracy:", accuracy_score(y, y_pred))
    print("Confusion Matrix:\n", confusion_matrix(y, y_pred))
    print("Classification Report:\n", classification_report(y, y_pred))

if __name__ == "__main__":
    evaluate()

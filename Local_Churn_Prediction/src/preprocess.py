import pandas as pd

def load_data(path: str) -> pd.DataFrame:
    df = pd.read_csv(path)
    return df

def clean_data(df: pd.DataFrame) -> pd.DataFrame:
    # Drop customerID
    df = df.drop('customerID', axis=1)

    # Convert TotalCharges to numeric
    df['TotalCharges'] = pd.to_numeric(df['TotalCharges'], errors='coerce')
    df['TotalCharges'] = df['TotalCharges'].fillna(df['TotalCharges'].median())

    # One-hot encode categorical vars
    df = pd.get_dummies(df, drop_first=True)
    return df

def save_processed_data(df: pd.DataFrame, path: str):
    df.to_csv(path, index=False)
    print(f"✅ Processed data saved at {path}")

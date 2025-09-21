import os
import pickle
import json
import numpy as np
import pandas as pd

# A list of the features your model was trained on,
# based on the columns in processed.csv
FEATURE_COLUMNS = [
    "SeniorCitizen", "tenure", "MonthlyCharges", "TotalCharges",
    "gender_Male", "Partner_Yes", "Dependents_Yes", "PhoneService_Yes",
    "MultipleLines_No phone service", "MultipleLines_Yes",
    "InternetService_Fiber optic", "InternetService_No",
    "OnlineSecurity_No internet service", "OnlineSecurity_Yes",
    "OnlineBackup_No internet service", "OnlineBackup_Yes",
    "DeviceProtection_No internet service", "DeviceProtection_Yes",
    "TechSupport_No internet service", "TechSupport_Yes",
    "StreamingTV_No internet service", "StreamingTV_Yes",
    "StreamingMovies_No internet service", "StreamingMovies_Yes",
    "Contract_One year", "Contract_Two year", "PaperlessBilling_Yes",
    "PaymentMethod_Credit card (automatic)",
    "PaymentMethod_Electronic check", "PaymentMethod_Mailed check"
]

def model_fn(model_dir):
    """
    Loads the pickled model from the directory provided by SageMaker.
    """
    model_path = os.path.join(model_dir, "churn_model.pkl")
    with open(model_path, 'rb') as f:
        model = pickle.load(f)
    return model

def input_fn(request_body, content_type):
    """
    Deserializes the request body to the correct format for predict_fn.
    """
    if content_type == 'application/json':
        data_dict = json.loads(request_body)
        data_df = pd.DataFrame([data_dict], columns=FEATURE_COLUMNS)
        return data_df.values
    else:
        raise ValueError(f"Content-type {content_type} not supported!")

def predict_fn(input_data, model):
    """
    Takes input data and a loaded model, then makes a prediction.
    """
    prediction = model.predict(input_data)
    probability = model.predict_proba(input_data)[:, 1]

    return {
        'churn_prediction': int(prediction[0]),
        'churn_probability': float(probability[0])
    }

def output_fn(prediction_output, accept):
    """
    Serializes the prediction result to the format requested by the client.
    """
    if accept == 'application/json':
        return json.dumps(prediction_output), accept
    else:
        raise ValueError(f"Accept type {accept} not supported!")
"""
Fraud Detection Data Generator
==============================
This module generates synthetic transaction and user data for fraud detection analysis.
The data simulates realistic transaction patterns with configurable fraud rates.

Author: Sai Santhosh V C
License: MIT 2026
"""

import pandas as pd
import numpy as np
import random
import json
import logging
from datetime import datetime, timedelta
from typing import Dict, List, Tuple, Optional
from dataclasses import dataclass, field
from pathlib import Path

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


@dataclass
class DataGeneratorConfig:
    """Configuration for the data generator."""
    num_transactions: int = 5000
    num_users: int = 1000
    date_range_days: int = 730
    fraud_rate: float = 0.15
    min_transaction_amount: float = 1.0
    max_transaction_amount: float = 1000.0
    min_age: int = 18
    max_age: int = 75
    output_format: str = "json"
    partition_by_year: bool = True
    

@dataclass
class TransactionTypes:
    """Transaction type constants."""
    PURCHASE: str = "Purchase"
    REFUND: str = "Refund"
    TRANSFER: str = "Transfer"
    
    @classmethod
    def all(cls) -> List[str]:
        return [cls.PURCHASE, cls.REFUND, cls.TRANSFER]


@dataclass
class PaymentMethods:
    """Payment method constants."""
    CREDIT_CARD: str = "Credit Card"
    PAYPAL: str = "PayPal"
    BANK_TRANSFER: str = "Bank Transfer"
    DEBIT_CARD: str = "Debit Card"
    
    @classmethod
    def all(cls) -> List[str]:
        return [cls.CREDIT_CARD, cls.PAYPAL, cls.BANK_TRANSFER, cls.DEBIT_CARD]


@dataclass
class Merchants:
    """Merchant constants."""
    merchants: List[str] = field(default_factory=lambda: [
        "Amazon", "Walmart", "Target", "eBay", "Best Buy",
        "Apple Store", "Nike", "Starbucks", "McDonald's", "Costco"
    ])
    
    def get_random(self) -> str:
        return random.choice(self.merchants)


class FraudDataGenerator:
    """
    Generates synthetic fraud detection data including users, transactions,
    and device information with realistic patterns.
    """
    
    def __init__(self, config: Optional[DataGeneratorConfig] = None):
        """Initialize the generator with configuration."""
        self.config = config or DataGeneratorConfig()
        self.merchants = Merchants()
        self._setup_date_range()
        self._generate_static_data()
        
    def _setup_date_range(self) -> None:
        """Set up the date range for transactions."""
        self.end_date = datetime.today()
        self.start_date = self.end_date - timedelta(days=self.config.date_range_days)
        logger.info(f"Date range: {self.start_date.date()} to {self.end_date.date()}")
        
    def _generate_static_data(self) -> None:
        """Generate static lookup data for users and locations."""
        self.cities = [
            "New York", "Los Angeles", "Chicago", "Houston", "Phoenix",
            "Philadelphia", "San Antonio", "San Diego", "Dallas", "San Jose",
            "Austin", "Jacksonville", "Fort Worth", "Columbus", "Charlotte",
            "Seattle", "Denver", "Boston", "Detroit", "Nashville"
        ]
        self.device_types = ["Mobile", "Desktop", "Tablet"]
        self.account_statuses = ["Active", "Suspended", "Closed"]
        
    def _generate_uuid(self) -> str:
        """Generate a UUID-like string."""
        import uuid
        return str(uuid.uuid4())
    
    def _generate_ip_address(self) -> str:
        """Generate a random IPv4 address."""
        return f"{random.randint(1, 255)}.{random.randint(0, 255)}.{random.randint(0, 255)}.{random.randint(0, 255)}"
    
    def _generate_coordinates(self) -> str:
        """Generate random geographic coordinates."""
        lat = round(random.uniform(-90, 90), 6)
        lon = round(random.uniform(-180, 180), 6)
        return f"{lat}, {lon}"
    
    def _random_date(self) -> datetime:
        """Generate a random date within the configured range."""
        delta = self.end_date - self.start_date
        random_days = random.randint(0, delta.days)
        random_seconds = random.randint(0, 86399)
        return self.start_date + timedelta(days=random_days, seconds=random_seconds)
    
    def generate_users(self) -> pd.DataFrame:
        """
        Generate synthetic user data.
        
        Returns:
            DataFrame with user information including demographics and account details.
        """
        logger.info(f"Generating {self.config.num_users} users...")
        
        users = []
        for i in range(1, self.config.num_users + 1):
            user = {
                "UserID": f"user_{i:05d}",
                "Age": random.randint(self.config.min_age, self.config.max_age),
                "Gender": random.choice(["Male", "Female", "Other"]),
                "AccountCreationDate": self._random_date().strftime("%Y-%m-%d"),
                "Location": random.choice(self.cities),
                "AccountStatus": random.choices(
                    self.account_statuses,
                    weights=[0.85, 0.10, 0.05]
                )[0],
                "DeviceID": self._generate_uuid(),
                "UserProfileCompleteness": random.randint(70, 100),
                "PreviousFraudAttempts": random.choices(
                    range(6),
                    weights=[0.7, 0.15, 0.08, 0.04, 0.02, 0.01]
                )[0]
            }
            users.append(user)
        
        df = pd.DataFrame(users)
        logger.info(f"Generated {len(df)} users successfully")
        return df
    
    def generate_transactions(self, user_ids: List[str]) -> pd.DataFrame:
        """
        Generate synthetic transaction data.
        
        Args:
            user_ids: List of user IDs to associate with transactions.
            
        Returns:
            DataFrame with transaction details including fraud indicators.
        """
        logger.info(f"Generating {self.config.num_transactions} transactions...")
        
        transactions = []
        for i in range(1, self.config.num_transactions + 1):
            transaction_date = self._random_date()
            suspicious_flag = random.choice([0, 1])
            
            # Determine fraud status based on suspicious flag and configured rate
            if suspicious_flag == 1 and random.random() < self.config.fraud_rate:
                is_fraud = 1
                transaction_status = "Under Review"
                anomaly_score = round(random.uniform(0.7, 1.0), 3)
            else:
                is_fraud = 0
                transaction_status = "Completed"
                anomaly_score = round(random.uniform(0.0, 0.3), 3)
            
            transaction = {
                "TransactionID": f"txn_{i:07d}",
                "UserID": random.choice(user_ids),
                "TransactionDate": transaction_date.strftime("%Y-%m-%d"),
                "TransactionAmount": round(
                    random.uniform(
                        self.config.min_transaction_amount,
                        self.config.max_transaction_amount
                    ), 2
                ),
                "TransactionType": random.choice(TransactionTypes.all()),
                "MerchantID": self.merchants.get_random(),
                "Currency": "USD",
                "TransactionStatus": transaction_status,
                "DeviceType": random.choice(self.device_types),
                "IP_Address": self._generate_ip_address(),
                "PaymentMethod": random.choice(PaymentMethods.all()),
                "LocationCoordinates": self._generate_coordinates(),
                "SuspiciousFlag": suspicious_flag,
                "IsFraud": is_fraud,
                "ReviewStatus": random.choice(["Approved", "Denied"]) if is_fraud else "N/A",
                "AnomalyScore": anomaly_score,
                "TransactionTime": transaction_date.strftime("%H:%M:%S")
            }
            transactions.append(transaction)
        
        df = pd.DataFrame(transactions)
        logger.info(f"Generated {len(df)} transactions successfully")
        logger.info(f"Fraud rate: {df['IsFraud'].mean():.2%}")
        return df
    
    def merge_data(self, transactions: pd.DataFrame, users: pd.DataFrame) -> pd.DataFrame:
        """
        Merge transaction and user data.
        
        Args:
            transactions: Transaction DataFrame
            users: User DataFrame
            
        Returns:
            Merged DataFrame with all transaction and user details.
        """
        logger.info("Merging transaction and user data...")
        merged = transactions.merge(users, on="UserID", how="left")
        logger.info(f"Merged dataset contains {len(merged)} records")
        return merged
    
    def partition_by_year(self, df: pd.DataFrame) -> Dict[str, List[dict]]:
        """
        Partition data by year for efficient storage.
        
        Args:
            df: DataFrame to partition
            
        Returns:
            Dictionary with years as keys and records as values.
        """
        logger.info("Partitioning data by year...")
        records = df.to_dict(orient="records")
        partitioned = {}
        
        for record in records:
            year = record["TransactionDate"][:4]
            if year not in partitioned:
                partitioned[year] = []
            partitioned[year].append(record)
        
        for year, data in partitioned.items():
            logger.info(f"Year {year}: {len(data)} records")
        
        return partitioned
    
    def save_to_json(self, data: Dict[str, List[dict]], output_dir: Path) -> None:
        """
        Save partitioned data to JSON files.
        
        Args:
            data: Partitioned data dictionary
            output_dir: Output directory path
        """
        output_dir = Path(output_dir)
        output_dir.mkdir(parents=True, exist_ok=True)
        
        for year, records in data.items():
            file_path = output_dir / f"transactions_{year}.json"
            with open(file_path, "w") as f:
                json.dump(records, f, indent=2)
            logger.info(f"Saved {len(records)} records to {file_path}")
    
    def save_to_csv(self, df: pd.DataFrame, output_path: Path) -> None:
        """
        Save data to CSV file.
        
        Args:
            df: DataFrame to save
            output_path: Output file path
        """
        output_path = Path(output_path)
        output_path.parent.mkdir(parents=True, exist_ok=True)
        df.to_csv(output_path, index=False)
        logger.info(f"Saved {len(df)} records to {output_path}")
    
    def generate_all(self, output_dir: Optional[Path] = None) -> pd.DataFrame:
        """
        Generate complete dataset with users and transactions.
        
        Args:
            output_dir: Optional output directory for saving files
            
        Returns:
            Complete merged DataFrame
        """
        logger.info("Starting data generation pipeline...")
        
        # Generate users
        users_df = self.generate_users()
        user_ids = users_df["UserID"].tolist()
        
        # Generate transactions
        transactions_df = self.generate_transactions(user_ids)
        
        # Merge data
        merged_df = self.merge_data(transactions_df, users_df)
        
        # Save if output directory provided
        if output_dir:
            output_dir = Path(output_dir)
            
            # Save partitioned JSON
            partitioned = self.partition_by_year(merged_df)
            self.save_to_json(partitioned, output_dir / "json")
            
            # Save complete CSV
            self.save_to_csv(merged_df, output_dir / "csv" / "all_transactions.csv")
            
            # Save users separately
            self.save_to_csv(users_df, output_dir / "csv" / "users.csv")
        
        logger.info("Data generation completed successfully!")
        return merged_df


class S3Uploader:
    """
    Uploads generated data to AWS S3.
    Requires boto3 and valid AWS credentials.
    """
    
    def __init__(self, bucket_name: str, region: str = "us-east-1"):
        """
        Initialize S3 uploader.
        
        Args:
            bucket_name: Target S3 bucket name
            region: AWS region
        """
        try:
            import boto3
            self.s3_client = boto3.client("s3", region_name=region)
            self.bucket_name = bucket_name
            logger.info(f"S3 uploader initialized for bucket: {bucket_name}")
        except ImportError:
            logger.error("boto3 not installed. Install with: pip install boto3")
            raise
    
    def upload_partitioned_data(
        self, 
        data: Dict[str, List[dict]], 
        folder_name: str = "raw_data"
    ) -> None:
        """
        Upload partitioned data to S3.
        
        Args:
            data: Partitioned data dictionary
            folder_name: Base folder name in S3
        """
        import os
        
        for year, records in data.items():
            partition_path = f"{folder_name}/year={year}/"
            file_key = os.path.join(partition_path, f"transactions_{year}.json")
            
            self.s3_client.put_object(
                Bucket=self.bucket_name,
                Key=file_key,
                Body=json.dumps(records),
                ContentType="application/json"
            )
            logger.info(f"Uploaded {len(records)} records to s3://{self.bucket_name}/{file_key}")


def main():
    """Main entry point for data generation."""
    # Configuration
    config = DataGeneratorConfig(
        num_transactions=5000,
        num_users=1000,
        date_range_days=730,
        fraud_rate=0.15
    )
    
    # Generate data
    generator = FraudDataGenerator(config)
    output_dir = Path(__file__).parent / "output"
    df = generator.generate_all(output_dir)
    
    # Print summary statistics
    print("\n" + "=" * 60)
    print("DATA GENERATION SUMMARY")
    print("=" * 60)
    print(f"Total Transactions: {len(df):,}")
    print(f"Unique Users: {df['UserID'].nunique():,}")
    print(f"Date Range: {df['TransactionDate'].min()} to {df['TransactionDate'].max()}")
    print(f"Total Amount: ${df['TransactionAmount'].sum():,.2f}")
    print(f"Fraud Transactions: {df['IsFraud'].sum():,} ({df['IsFraud'].mean():.2%})")
    print(f"Average Anomaly Score: {df['AnomalyScore'].mean():.3f}")
    print("=" * 60)
    
    # Optional: Upload to S3 (uncomment to use)
    # uploader = S3Uploader("fraud-detection-raw-data", "eu-central-1")
    # partitioned = generator.partition_by_year(df)
    # uploader.upload_partitioned_data(partitioned)


if __name__ == "__main__":
    main()

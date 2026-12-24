"""Runs three example questions against adae.csv."""


from pathlib import Path

import pandas as pd

from question_4 import ClinicalTrialDataAgent

ae = pd.read_csv(Path(__file__).parent / "adae.csv")
agent = ClinicalTrialDataAgent(ae)
print("Mode:", "OpenAI" if agent.use_llm else "mock")

questions = [
    "Give me the subjects who had Adverse events of Moderate severity",
    "Which subjects had headache?",
    "Show subjects with cardiac adverse events",
]

for question in questions:
    result = agent.ask(question)
    print("\nQuestion:", result["question"])
    print("Query:   ", result["query"])
    print("Count:   ", result["count"])
    print("IDs:     ", result["subject_ids"])

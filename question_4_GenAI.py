"""Question 4: GenAI Clinical Data Assistant.

Flow: Prompt -> Parse (LLM or mock) -> Execute (pandas filter).
"""
import json
import os
import re

import pandas as pd

# 1. Schema definition: the columns the LLM is allowed to choose from
SCHEMA = {
    "AESEV": "Severity or intensity of the adverse event",
    "AETERM": "Reported name of a specific condition or symptom, e.g. headache",
    "AESOC": "Body system (system organ class), e.g. cardiac or skin",
}


class ClinicalTrialDataAgent:
    def __init__(self, df, model="gpt-4o-mini"):
        self.df = df
        self.model = model
        self.use_llm = bool(os.getenv("OPENAI_API_KEY"))

    # Prompt
    def build_prompt(self, question):
        # Real values of the short lists help the LLM return matching text
        sev = sorted(self.df["AESEV"].dropna().unique())
        soc = sorted(self.df["AESOC"].dropna().unique())
        return (
            "You translate questions about an adverse events dataset into a filter.\n"
            f"Columns: {json.dumps(SCHEMA)}\n"
            f"AESEV values: {sev}\n"
            f"AESOC values: {soc}\n"
            "Return target_column (one of the columns) and filter_value "
            "(the value to search for).\n"
            f"Question: {question}"
        )

    # Parse
    def parse_question(self, question):
        prompt = self.build_prompt(question)
        if not self.use_llm:
            return self._mock_llm(question)

        # Imported here so that mock mode runs without LangChain installed
        from typing import Literal
        from langchain_openai import ChatOpenAI
        from pydantic import BaseModel

        class Query(BaseModel):
            target_column: Literal["AESEV", "AETERM", "AESOC"]
            filter_value: str

        llm = ChatOpenAI(model=self.model, temperature=0)
        return llm.with_structured_output(Query).invoke(prompt).model_dump()

    def _mock_llm(self, question):
        """Stand-in for the LLM when there is no API key.

        It uses simple keyword rules and only handles basic phrasing.
        """
        q = question.lower()
        severity = re.search(r"\b(mild|moderate|severe)\b", q)
        if severity:
            return {"target_column": "AESEV", "filter_value": severity.group(1).upper()}

        for system in ("cardiac", "skin", "nervous", "gastrointestinal","infections","respiratory","general",
                       "musculoskeletal","renal","eye","psychiatric","nervous","metabolism"):
            if system in q:
                return {"target_column": "AESOC", "filter_value": system.upper()}

        term = re.search(r"(?:had|with|experienced)\s+(.+?)[?.]*$", q)
        if term:
            return {"target_column": "AETERM", "filter_value": term.group(1).upper()}

        raise ValueError(f"Mock mode cannot understand: {question}")

    # Execute
    def execute(self, query):
        column = query["target_column"]
        value = query["filter_value"].strip()
        if column not in SCHEMA:
            raise ValueError(f"Column not allowed: {column}")
        if not value:
            raise ValueError("Empty filter value")

        values = self.df[column].fillna("").str.upper()
        if column == "AESEV":
            mask = values == value.upper()  # exact match for categories
        else:
            # partial match, so SKIN finds the full system organ class name
            mask = values.str.contains(value.upper(), regex=False)

        ids = sorted(self.df.loc[mask, "USUBJID"].dropna().unique().tolist())
        return {"count": len(ids), "subject_ids": ids}

    def ask(self, question):
        query = self.parse_question(question)
        return {"question": question, "query": query, **self.execute(query)}

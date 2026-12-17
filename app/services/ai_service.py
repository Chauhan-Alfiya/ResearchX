
from groq import Groq
from config import GROQ_API_KEY, GROQ_MODEL

client = Groq(api_key=GROQ_API_KEY)


def generate_ai_response(user_question):

    response = client.chat.completions.create(
        model=GROQ_MODEL,
        messages=[
            {
                "role": "system",
                "content": """
                You are ResearchX, an AI Research Assistant.

                Your responsibilities:
                - Understand research topics.
                - Explain complex information simply.
                - Identify important research points.
                - Organize answers using headings and bullet points.
                - Provide detailed and meaningful responses.
                """
            },
            {
                "role": "user",
                "content": user_question
            }
        ],
        max_tokens=1000
    )

    return response.choices[0].message.content

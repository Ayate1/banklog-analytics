"""Stateless per-question API. Cloud Run IAM is the production auth boundary."""
from uuid import uuid4
import logging
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from google.adk.runners import Runner
from google.adk.sessions import InMemorySessionService
from google.adk.agents.run_config import RunConfig
from google.genai import types
from banklog_copilot.agent import root_agent

app = FastAPI(title='BankLog AI Copilot', version='0.1.0')
logger = logging.getLogger(__name__)
APP_NAME = 'banklog_copilot'

class Question(BaseModel):
    question: str = Field(min_length=1, max_length=1500)

@app.get('/health')
def health():
    return {'status': 'ok', 'scope': 'process only'}

@app.post('/ask')
async def ask(body: Question):
    if not body.question.strip():
        raise HTTPException(422, 'Question vide')
    # No shared session, no client-controlled user/session IDs.
    sessions = InMemorySessionService()
    user_id = uuid4().hex
    session = await sessions.create_session(app_name=APP_NAME, user_id=user_id)
    runner = Runner(agent=root_agent, app_name=APP_NAME, session_service=sessions)
    answer, evidence = '', []
    try:
        async for event in runner.run_async(
            user_id=user_id, session_id=session.id,
            new_message=types.Content(role='user', parts=[types.Part(text=body.question)]),
            run_config=RunConfig(max_llm_calls=6),
        ):
            for response in event.get_function_responses():
                evidence.append({'tool': response.name, 'result': response.response})
            if event.is_final_response() and event.content:
                answer = '\n'.join(p.text for p in (event.content.parts or []) if p.text and not p.thought)
    except Exception:
        logger.warning('Agent execution failed', exc_info=False)
        raise HTTPException(502, 'Agent indisponible ; vérifier configuration et quotas.')
    if not answer:
        raise HTTPException(502, 'Aucune réponse finale de l’agent.')
    return {'answer': answer, 'evidence': evidence, 'request_id': user_id}

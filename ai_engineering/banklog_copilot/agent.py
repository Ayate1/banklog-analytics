import os
from dotenv import load_dotenv
from google.adk.agents import Agent
from banklog_core.tools import TOOLS
from .prompts import INSTRUCTION

load_dotenv()
root_agent = Agent(
    name='banklog_copilot',
    model=os.environ.get('BANKLOG_MODEL', 'gemini-2.5-flash'),
    description='Assistant analytique en lecture seule pour BankLog Analytics.',
    instruction=INSTRUCTION,
    tools=TOOLS,
)

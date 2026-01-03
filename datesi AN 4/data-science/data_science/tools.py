# Copyright 2025 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""Tools for the Analytics-only Data Science Agent."""

import logging

from google.adk.tools import ToolContext
from google.adk.tools.agent_tool import AgentTool

from .sub_agents import analytics_agent

logger = logging.getLogger(__name__)


async def call_analytics_agent(
    question: str,
    tool_context: ToolContext,
):
    """
    データ分析エージェントを呼び出します。

    アップロードされたファイル（CSV、Excel、JSON等）の分析、
    統計計算、グラフ作成などを実行します。

    利用可能なPythonモジュール:
    * pandas - データ操作・分析
    * numpy - 数値計算
    * matplotlib.pyplot - グラフ作成
    * seaborn - 統計的可視化
    * scipy - 科学計算・統計
    * scikit-learn - 機械学習

    実行可能なタスク:
    * CSV、Excel、JSONファイルの読み込みと分析
    * 基本統計量の計算（平均、中央値、標準偏差など）
    * データの可視化（グラフ、チャート作成）
    * 相関分析、回帰分析
    * クラスタリング、分類などの機械学習

    Args:
        question (str): 分析リクエスト（自然言語）

    Returns:
        分析結果（テキスト、数値、グラフなど）
    """
    logger.debug("call_analytics_agent: %s", question)

    # Build the question for analytics agent
    question_with_context = f"""
Question to answer: {question}

If the user has uploaded a file, load it using pandas:
- For CSV: pd.read_csv('filename.csv')
- For Excel: pd.read_excel('filename.xlsx')
- For JSON: pd.read_json('filename.json')

First, explore the data structure using the explore_df function.
Then perform the requested analysis step by step.
"""

    agent_tool = AgentTool(agent=analytics_agent)

    analytics_agent_output = await agent_tool.run_async(
        args={"request": question_with_context}, tool_context=tool_context
    )
    tool_context.state["analytics_agent_output"] = analytics_agent_output
    return analytics_agent_output

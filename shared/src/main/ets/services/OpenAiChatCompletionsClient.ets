import { common } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { AxiosHttpClient, AxiosTextResponse } from '../network/AxiosHttpClient'
import { ResponsesInputMessage, buildPublicResponsesRequest } from '../network/OpenAiResponsesRequest'
import { applyOpenAiSessionHeader, resolveOpenAiEndpoint } from '../network/OpenAiEndpoint'
import { ExperimentalCodexResponsesTextService } from './ExperimentalCodexResponsesTextService'
import { ChatCompletionsTextProtocol, MAX_OPENAI_TRANSLATION_RESPONSE_BYTES, ResponsesTextProtocol } from './ResponsesTextProtocol'

const TRANSLATION_CONNECT_TIMEOUT_MS: number = 12000
const PUBLIC_LLM_READ_TIMEOUT_MS: number = 120000

class ChatMessage {
  role: string = ''
  content: string = ''
}

class ChatCompletionRequest {
  model: string = ''
  messages: ChatMessage[] = []
  stream: boolean = false
  temperature?: number
}

class ChatCompletionRequestWithReasoning extends ChatCompletionRequest {
  reasoning_effort: string = ''
}

/** Builds the Chat Completions payload without model-capability discovery or fallback. */
export class ChatCompletionRequestBuilder {
  static build(
    model: string,
    instructions: string,
    input: string,
    reasoningEffort: string,
  ): string {
    const system: ChatMessage = new ChatMessage()
    system.role = 'system'
    system.content = instructions
    const user: ChatMessage = new ChatMessage()
    user.role = 'user'
    user.content = input
    if (reasoningEffort.length === 0) {
      const body: ChatCompletionRequest = new ChatCompletionRequest()
      body.model = model
      body.temperature = 0.3
      body.messages = [system, user]
      return JSON.stringify(body)
    }
    const body: ChatCompletionRequestWithReasoning = new ChatCompletionRequestWithReasoning()
    body.model = model
    body.messages = [system, user]
    body.reasoning_effort = reasoningEffort
    return JSON.stringify(body)
  }
}

export class OpenAiChatCompletionsConfig {
  baseUrl: string = ''
  modelId: string = ''
  reasoningEffort: string = ''
  apiKey: string = ''
  generationApi: string = 'chat'
  sourceProfileId: string = ''
}

export class OpenAiChatCompletionsClient {
  static async requestText(instructions: string, text: string, runtime: OpenAiChatCompletionsConfig,
    context: common.UIAbilityContext): Promise<string> {
    if (runtime.generationApi === 'codex') {
      return ExperimentalCodexResponsesTextService.generate(
        context,
        runtime.sourceProfileId,
        runtime.modelId,
        instructions,
        text,
        runtime.reasoningEffort,
      )
    }
    const api: string = runtime.generationApi
    if (api !== 'responses' && api !== 'chat') throw new Error('Selected LLM source has no generation API')
    const endpoint: string = resolveOpenAiEndpoint(runtime.baseUrl, api === 'responses' ? '/responses' : '/chat/completions')
    const headers: Record<string, string> = {
      'User-Agent': 'NextN',
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    }
    if (runtime.apiKey.length > 0) headers['Authorization'] = 'Bearer ' + runtime.apiKey
    applyOpenAiSessionHeader(endpoint, headers, (): string => util.generateRandomUUID(true))
    const message: ResponsesInputMessage = new ResponsesInputMessage()
    message.content = [{ type: 'input_text', text: text }]
    const body: string = api === 'responses'
      ? buildPublicResponsesRequest(runtime.modelId, message, false, runtime.reasoningEffort, instructions)
      : ChatCompletionRequestBuilder.build(runtime.modelId, instructions, text, runtime.reasoningEffort)
    let response: AxiosTextResponse
    try {
      response = await AxiosHttpClient.requestText(
        endpoint, 'POST', headers, body, TRANSLATION_CONNECT_TIMEOUT_MS,
        PUBLIC_LLM_READ_TIMEOUT_MS, MAX_OPENAI_TRANSLATION_RESPONSE_BYTES, null, 0,
      )
    } catch (error) {
      const timedOut: boolean = (error as Error).message.toLowerCase().includes('timeout')
      throw new Error(timedOut ? 'LLM request timed out' : 'LLM transport failed')
    }
    if (response.statusCode !== 200) throw new Error('LLM HTTP ' + response.statusCode)
    return api === 'responses'
      ? ResponsesTextProtocol.extract(response.body, false)
      : ChatCompletionsTextProtocol.extract(response.body)
  }

}

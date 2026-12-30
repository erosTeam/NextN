import { LlmSourceSecretVault } from './LlmSourceSecretVault'
import { common } from '@kit.AbilityKit'
import { CodexOAuthTokenSet } from '../model/ComicTranslationProvider'
import {
  CodexOAuthTokenCodec,
} from './CodexOAuthTokenCodec'
import {
  LlmSourceProfileContract,
  MAX_LLM_SOURCE_ID_CHARS,
  MAX_LLM_SOURCE_PROFILES,
} from './LlmSourceProfileContract'

const MAX_LLM_CACHE_MAP_CHARS: number = 8 * 1024 * 1024

type SecretStringMap = Record<string, string>

/** Device persistence for source-scoped credentials. No method logs secret values. */
export class LlmSourceSecretStore {
  static decodeCacheMap(rawText: string): SecretStringMap {
    return LlmSourceSecretStore.decodeStringMap(
      rawText,
      MAX_LLM_CACHE_MAP_CHARS,
      MAX_LLM_CACHE_MAP_CHARS,
    )
  }

  static encodeCacheMap(values: SecretStringMap): string {
    return LlmSourceSecretStore.encodeStringMap(
      values,
      MAX_LLM_CACHE_MAP_CHARS,
      MAX_LLM_CACHE_MAP_CHARS,
    )
  }

  static async readApiKey(
    context: common.UIAbilityContext,
    sourceProfileId: string,
    expectedIdentity: string = '',
  ): Promise<string> {
    const key = await LlmSourceSecretVault.readApiKey(context, sourceProfileId)
    if (expectedIdentity.length > 0 && (key.length === 0 ||
      !LlmSourceSecretVault.apiKeyMatchesIdentity(key, expectedIdentity))) {
      // A metadata-only restore must never send a previous account's key.
      return ''
    }
    return key
  }

  static async readCodexTokens(context: common.UIAbilityContext,
    sourceProfileId: string): Promise<CodexOAuthTokenSet | null> {
    return CodexOAuthTokenCodec.parse(await LlmSourceSecretVault.readOAuth(context, sourceProfileId))
  }

  static saveCodexTokens(context: common.UIAbilityContext, sourceProfileId: string,
    tokens: CodexOAuthTokenSet | null, previousRefreshToken: string = ''): Promise<void> {
    return LlmSourceSecretVault.updateOAuth(context, sourceProfileId, (previous: string): string => {
      if (previousRefreshToken.length > 0 &&
        CodexOAuthTokenCodec.parse(previous)?.refreshToken !== previousRefreshToken) {
        throw new Error('LLM source credentials changed')
      }
      return tokens === null ? '' : CodexOAuthTokenCodec.serialize(tokens)
    })
  }

  static decodeStringMap(rawText: string, maxStoreChars: number, maxValueChars: number): SecretStringMap {
    const values: SecretStringMap = {}
    if (rawText.length === 0) {
      return values
    }
    if (rawText.length > maxStoreChars) {
      throw new Error('LLM source secret store is too large')
    }
    const raw: SecretStringMap = JSON.parse(rawText) as SecretStringMap
    if (raw === null || typeof raw !== 'object' || Array.isArray(raw)) {
      throw new Error('LLM source secret store is invalid')
    }
    const keys: string[] = Object.keys(raw)
    if (keys.length > MAX_LLM_SOURCE_PROFILES) {
      throw new Error('LLM source secret store has too many records')
    }
    for (let index: number = 0; index < keys.length; index++) {
      LlmSourceSecretStore.validateSourceId(keys[index])
      if (typeof raw[keys[index]] !== 'string' || raw[keys[index]].length > maxValueChars) {
        throw new Error('LLM source secret record is invalid')
      }
      values[keys[index]] = raw[keys[index]]
    }
    return values
  }

  static encodeStringMap(values: SecretStringMap, maxStoreChars: number, maxValueChars: number): string {
    const keys: string[] = Object.keys(values).sort()
    if (keys.length > MAX_LLM_SOURCE_PROFILES) {
      throw new Error('LLM source secret store has too many records')
    }
    const canonical: SecretStringMap = {}
    for (let index: number = 0; index < keys.length; index++) {
      LlmSourceSecretStore.validateSourceId(keys[index])
      if (typeof values[keys[index]] !== 'string' || values[keys[index]].length > maxValueChars) {
        throw new Error('LLM source secret record is invalid')
      }
      canonical[keys[index]] = values[keys[index]]
    }
    const encoded: string = JSON.stringify(canonical)
    if (encoded.length > maxStoreChars) {
      throw new Error('LLM source secret store is too large')
    }
    return encoded
  }

  private static validateSourceId(sourceProfileId: string): void {
    if (sourceProfileId.length === 0 ||
      LlmSourceProfileContract.canonicalText(sourceProfileId, MAX_LLM_SOURCE_ID_CHARS) !==
        sourceProfileId) {
      throw new Error('LLM source secret reference is invalid')
    }
  }

  private static credential(value: string, maxChars: number, required: boolean): string {
    if (typeof value !== 'string' || value.length > maxChars || value !== value.trim()) {
      throw new Error('LLM source credential is invalid')
    }
    if (required && value.length === 0) {
      throw new Error('LLM source credential is incomplete')
    }
    for (let index: number = 0; index < value.length; index++) {
      const code: number = value.charCodeAt(index)
      if (code <= 31 || code === 127) {
        throw new Error('LLM source credential is invalid')
      }
    }
    return value
  }
}

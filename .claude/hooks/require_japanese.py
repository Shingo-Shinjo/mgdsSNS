#!/usr/bin/env python3
"""Stop フック：このターンのアシスタントの文章に英語の文が含まれていたら、終了を止めて日本語で書き直させる。

- コードブロック・インラインコード・URL・ファイルパス・引用（「」や""）は対象外（コマンドや識別子は英語でよい）
- 英数字の語が4つ以上続き、そのうち3つ以上が英単語なら「英語の文」とみなす
- 無限ループを防ぐため、すでにこのフックで続行中（stop_hook_active）のときは止めない
"""
import json
import re
import sys

# 英数字の語が空白区切りで4つ以上続き、そのうち3つ以上が英単語なら「英語の文」とみなす
TOKEN_RUN = re.compile(r"(?:\b[A-Za-z0-9][A-Za-z0-9'’-]*[,.:;!?]?[ \t]+){3,}[A-Za-z0-9][A-Za-z0-9'’-]*")
ALPHA_WORD = re.compile(r"\b[A-Za-z][A-Za-z'’-]*")


def has_english_sentence(line):
    return any(len(ALPHA_WORD.findall(m.group())) >= 3 for m in TOKEN_RUN.finditer(line))


def turn_texts(transcript_path):
    """最後のユーザー発言以降に、アシスタントが書いたテキストを集める"""
    texts = []
    with open(transcript_path, encoding="utf-8") as f:
        for line in f:
            try:
                entry = json.loads(line)
            except json.JSONDecodeError:
                continue
            message = entry.get("message") or {}
            content = message.get("content")
            if entry.get("type") == "user" and not entry.get("isMeta"):
                # tool_result だけのメッセージはユーザーの発言ではない
                if isinstance(content, str) or (
                    isinstance(content, list)
                    and any(isinstance(c, dict) and c.get("type") == "text" for c in content)
                ):
                    texts = []
            elif entry.get("type") == "assistant" and isinstance(content, list):
                texts += [c.get("text", "") for c in content if isinstance(c, dict) and c.get("type") == "text"]
    return texts


def english_lines(text):
    text = re.sub(r"```.*?```", " ", text, flags=re.S)  # コードブロック
    text = re.sub(r"`[^`\n]*`", " ", text)  # インラインコード
    text = re.sub(r"https?://\S+", " ", text)  # URL
    text = re.sub(r"\S*/\S+", " ", text)  # パス
    text = re.sub(r'「[^」]*」|『[^』]*』|“[^”]*”|"[^"\n]*"', " ", text)  # 引用（固有名詞や画面の文言）
    found = []
    for line in text.splitlines():
        if has_english_sentence(line):
            found.append(line.strip()[:120])
    return found


def main():
    data = json.load(sys.stdin)
    if data.get("stop_hook_active"):
        return 0

    texts = []
    if data.get("transcript_path"):
        try:
            texts = turn_texts(data["transcript_path"])
        except OSError:
            pass
    if data.get("last_assistant_message"):
        texts.append(str(data["last_assistant_message"]))

    found = [line for text in texts for line in english_lines(text)]
    if not found:
        return 0

    sample = "\n".join(f"- {line}" for line in found[:5])
    print(json.dumps({
        "decision": "block",
        "reason": (
            "ユーザーへの文章に英語の文が含まれています。このプロジェクトでは、説明・途中報告・最終報告を"
            "例外なくすべて日本語で書く決まりです（CLAUDE.md・メモリ参照）。"
            "このターンで伝えた内容（結果・変更点・注意点）を、すべて日本語で書き直して報告してください。"
            "コード・コマンド・識別子はコードとして書いてかまいません。\n見つかった英語の行:\n" + sample
        ),
    }, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())

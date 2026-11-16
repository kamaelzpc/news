#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import argparse
import os
import sys
import time
from datetime import datetime, timedelta, timezone

import feedparser
import requests

# 科技资讯RSS源
RSS_SOURCES = [
    {"name": "36氪", "url": "https://www.36kr.com/feed"},
    {"name": "IT之家", "url": "https://www.ithome.com/rss/"},
    {"name": "爱范儿", "url": "https://www.ifanr.com/feed/"},
    {"name": "TechCrunch", "url": "https://techcrunch.com/feed/"},
    {"name": "少数派", "url": "https://sspai.com/feed"},
]

def get_rss_news(source, hours=24):
    """抓取RSS源过去24小时的新闻"""
    news_list = []
    try:
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        }
        response = requests.get(source["url"], headers=headers, timeout=15)
        response.raise_for_status()

        feed = feedparser.parse(response.content)
        cutoff_time = datetime.now(timezone.utc) - timedelta(hours=hours)

        for entry in feed.entries[:15]:
            if hasattr(entry, 'published') and entry.published:
                try:
                    published_utc = datetime(*entry.published_parsed[:6], tzinfo=timezone.utc)
                    if published_utc > cutoff_time:
                        published_local = published_utc.astimezone()
                        news_list.append({
                            "title": entry.title,
                            "link": entry.link,
                            "source": source["name"],
                            "time": published_local.strftime("%m-%d %H:%M"),
                            "timestamp": published_utc.timestamp(),
                        })
                except (TypeError, ValueError, OverflowError):
                    pass
    except Exception as e:
        print(f"抓取 {source['name']} 失败: {e}")

    return news_list

def send_to_wechat(send_key, title, desp):
    """通过Server酱推送消息到微信"""
    url = f"https://sctapi.ftqq.com/{send_key}.send"

    data = {
        "text": title,
        "desp": desp,
        "channel": 9
    }

    try:
        response = requests.post(url, data=data, timeout=10)
        result = response.json()
        if result.get("code") == 0:
            print("微信推送成功!")
            return True
        else:
            print(f"推送失败: {result}")
            return False
    except Exception as e:
        print(f"推送异常: {e}")
        return False

def main():
    parser = argparse.ArgumentParser(description="抓取近期科技资讯并通过 Server酱 推送到微信")
    parser.add_argument("--hours", type=int, default=24, help="抓取最近多少小时的资讯，默认 24")
    parser.add_argument("--dry-run", action="store_true", help="只抓取并显示结果，不发送微信")
    args = parser.parse_args()

    send_key = os.environ.get("SEND_KEY", "").strip()
    if not send_key and not args.dry_run:
        print("错误: 请设置 SEND_KEY 环境变量，或填入本机 .env 文件")
        return False

    print("开始抓取科技资讯...")
    all_news = []

    for source in RSS_SOURCES:
        news = get_rss_news(source, hours=args.hours)
        all_news.extend(news)
        time.sleep(1)

    deduplicated = {}
    for news in all_news:
        key = (news["link"].split("?", 1)[0] or news["title"]).strip().lower()
        deduplicated.setdefault(key, news)
    all_news = list(deduplicated.values())
    all_news.sort(key=lambda x: x["timestamp"], reverse=True)

    if not all_news:
        print("未获取到最新资讯")
        return True

    title = f"科技资讯 {datetime.now().strftime('%Y-%m-%d %H:%M')}"

    desp_lines = ["## 今日科技资讯\n"]
    current_source = None

    for news in all_news[:20]:
        if news["source"] != current_source:
            desp_lines.append(f"\n### {news['source']}\n")
            current_source = news["source"]
        desp_lines.append(f"- [{news['title']}]({news['link']}) {news['time']}\n")

    desp = "\n".join(desp_lines)

    if args.dry_run:
        print(f"抓取测试成功，共获取 {len(all_news)} 条资讯。")
        print(title)
        print(desp)
        return True

    print(f"共获取 {len(all_news)} 条资讯，推送中...")
    return send_to_wechat(send_key, title, desp)

if __name__ == "__main__":
    sys.exit(0 if main() else 1)

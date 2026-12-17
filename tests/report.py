"""Summarize deterministic Street Wars games. Only wins count in decisive rates."""
import argparse
import csv
from collections import Counter
from statistics import median, mean

COLUMNS = """id p_strategy s_strategy p_spawn winner seconds p_recruits s_recruits
p_cash_earned s_cash_earned p_hq s_hq p_army_peak s_army_peak first_contact
first_loss early_loser p_first_recruit p_first_wave p_hq2 p_hq3 s_first_recruit
s_first_wave s_hq2 s_hq3""".split()
STYLES = ["Натиск", "Экономика", "Баланс", "Танки", "Контратака"]


def read(path):
    with open(path, newline="", encoding="utf-8-sig") as src:
        games = [list(map(int, row)) for row in csv.reader(src) if row and row != COLUMNS]
    if not games or len(set(row[0] for row in games)) != len(games):
        raise ValueError(f"{path} — пустая серия или повтор номера матча")
    for row in games:
        n = row[0]
        if len(row) != len(COLUMNS) or row[1:4] != [n // 10 % 5, n // 2 % 5, n % 2]:
            raise ValueError(f"{path} — неверный формат или стартовые условия в матче {n}")
        if row[4] not in [-1, 0, 1, 2] or not 0 < row[5] <= 1500:
            raise ValueError(f"{path} — некорректный результат матча {n}")
    return sorted(games)


def rate(n, total):
    return f"{100 * n / total:.2f}%" if total else "—"


def summarize(games):
    n = len(games)
    results = Counter(g[4] for g in games)
    decided = results[0] + results[1]
    times = [g[5] for g in games]
    print(f"Партий {n}, Панки {results[0]}, Скинхеды {results[1]}, ничьи {results[2]}, лимит {results[-1]}")
    print("Среди побед", rate(results[0], decided), rate(results[1], decided))
    print("Побед с юга", sum(g[3] == g[4] for g in games), "из", decided)
    print("Время с лимитом в секундах, среднее и медиана", round(mean(times), 1), median(times))
    print("До 5 минут", sum(t < 300 for t in times), "от 12 до 18", sum(720 <= t <= 1080 for t in times))
    print("Медиана до победы", median([g[5] for g in games if g[4] in (0, 1)] or [-1]))
    losers = [g for g in games if g[16] in (0, 1)]
    returns = sum(g[4] == g[16] for g in losers)
    print("Отыгрались", returns, "из", len(losers), rate(returns, len(losers)))
    print("Отыгрались среди побед", rate(returns, sum(g[4] in (0, 1) for g in losers)))
    print("Медиана контакта", median([g[14] for g in games if g[14] >= 0] or [-1]))
    print("Стратегия, победы, поражения, ничьи, лимит, доля побед среди решающих и всех.")
    print("Далее медианы первого бойца, атаки, штаба II, III, пика армии, найма и добычи баксов.")
    for strategy in range(6):
        group = [(g, f) for g in games for f in (0, 1) if strategy == 5 or g[1 + f] == strategy]
        if not group:
            continue
        won = sum(g[4] == f for g, f in group)
        lost = sum(g[4] == 1 - f for g, f in group)
        draws = sum(g[4] == 2 for g, _ in group)
        stats = []
        for j, step in [(17, 4), (18, 4), (19, 4), (20, 4), (12, 1), (6, 1), (8, 1)]:
            observed = [g[j + f * step] for g, f in group if g[j + f * step] >= 0]
            stats.append(median(observed) if observed else "—")
        print((STYLES + ["Все"])[strategy], won, lost, draws, len(group) - won - lost - draws,
              rate(won, won + lost), rate(won, len(group)), *stats)
    for j in (19, 20):
        print(COLUMNS[j][2:], sum(g[j + 4 * f] >= 0 for g in games for f in (0, 1)), "из", 2 * n)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input")
    parser.add_argument("--csv", help="Write a sorted copy with column names")
    parser.add_argument("--first", type=int, help="Limit to the first N matches")
    args = parser.parse_args()
    matches = read(args.input)[:args.first]
    if args.csv:
        with open(args.csv, "w", newline="", encoding="utf-8") as output:
            writer = csv.writer(output)
            writer.writerow(COLUMNS)
            writer.writerows(matches)
    summarize(matches)

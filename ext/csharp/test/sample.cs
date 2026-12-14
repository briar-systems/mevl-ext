// Inventory.cs: stock on hand
#nullable enable
#if DEBUG && !NET8_0
#define TRACE_STOCK
#endif
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace Example.Inventory;

/* a block comment
   over two lines */
[Flags]
public enum Kind : byte { None = 0, Fragile = 0x1, Cold = 0b0000_0010 }

public record Item(string Name, decimal Price, Kind Kind = Kind.None);

/// <summary>What is on the shelves.</summary>
[Serializable]
[StructLayout(LayoutKind.Sequential, Pack = 1)]
public sealed class Stock<TKey> where TKey : notnull
{
    #region Fields
    private const int MaxItems = 1_000_000;
    private const ulong Mask = 0xFFFF_FFFFUL;
    private static readonly double Epsilon = 1.5e-3 + 2.0f + 100m;
    private readonly Dictionary<TKey, Item> items = new();
    private static readonly char[] Quotes = { 'a', '\n', '\'', '\\', '"', '\x41' };
    #endregion

    public int Count => items.Count;
    public required string Owner { get; init; }
    public event EventHandler<Item>? Added;

    public Item this[TKey key] => items.TryGetValue(key, out var item) ? item : throw new KeyNotFoundException();

    [Obsolete("use TryAdd", error: false)]
    public bool Add(TKey key, Item item)
    {
        if (items.Count >= MaxItems || item is not { Price: > 0 }) return false;
        items[key] = item with { Name = item.Name.Trim() };
        Added?.Invoke(this, item);
        return true;
    }

    public string Describe(TKey key, int @class = 0)
    {
        var item = this[key];
        string query = @"select name, price
            from items where kind = 1";
        string named = @"select ""name"", price
            from ""items"" order by ""name""";
        string path = @"C:\stock\""new""\list.txt";
        string line = $"{item.Name,-10} costs {item.Price:C2} in \"{@class}\"";
        string json = """
            { "name": "shelf", "count": 3 }
            """;
        string deep = """" holds """ inside """";
        string filled = $"""
            {item.Name} is "here"
            """ + $$"""{"price": {{item.Price}}}""" + @$"{key}\";
        return item.Kind switch
        {
            Kind.Fragile or Kind.Cold when item.Price > 100m => $@"{path}: {query} {line}",
            _ => nameof(Kind.None) + json + deep + filled + named,
        };
    }

    public static async IAsyncEnumerable<int> CountAsync(int[] sizes)
    {
        int[] more = [.. sizes, 1, 2];
        int[][] pairs =
        [
            [1, 2],
            [3, new Random().Next(MaxItems)],
        ];
        foreach (var n in more) { await Task.Delay(n); yield return n * (int)(Mask >> 28); }
    }
}

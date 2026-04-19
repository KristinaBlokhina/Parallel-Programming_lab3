using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

class Program
{
    static void Main(string[] args)
    {
        int bufferSize, totalItems, numProducers, numConsumers;
        
        // Якщо параметри не передані - використовуємо значення за замовчуванням
        if (args.Length >= 4)
        {
            bufferSize = int.Parse(args[0]);
            totalItems = int.Parse(args[1]);
            numProducers = int.Parse(args[2]);
            numConsumers = int.Parse(args[3]);
        }
        else
        {
            // Значення за замовчуванням (можете змінювати)
            bufferSize = 5;
            totalItems = 20;
            numProducers = 3;
            numConsumers = 2;
            Console.WriteLine("Параметри не задано. Використовуються значення за замовчуванням:");
        }
        
        Console.WriteLine("=== Producer-Consumer Problem (C#) ===");
        Console.WriteLine($"Buffer Size: {bufferSize}");
        Console.WriteLine($"Total Items: {totalItems}");
        Console.WriteLine($"Producers: {numProducers}");
        Console.WriteLine($"Consumers: {numConsumers}");
        Console.WriteLine("========================================\n");
        
        var buffer = new Buffer(bufferSize, totalItems);
        var tasks = new List<Task>();
        
        for (int i = 0; i < numProducers; i++)
        {
            int id = i + 1;
            tasks.Add(Task.Run(() => new Producer(buffer, id).Run()));
        }
        
        for (int i = 0; i < numConsumers; i++)
        {
            int id = i + 1;
            tasks.Add(Task.Run(() => new Consumer(buffer, id).Run()));
        }
        
        Task.WaitAll(tasks.ToArray());
        
        Console.WriteLine("\n=== All work completed! ===");
        Console.WriteLine($"Total produced: {buffer.GetProducedCount()}, Total consumed: {buffer.GetConsumedCount()}");
        Console.WriteLine("\nНатисніть ENTER для виходу...");
        Console.ReadLine();
    }
}

// ============== КЛАС BUFFER ==============
class Buffer
{
    private readonly int[] buffer;
    private int inPtr = 0;
    private int outPtr = 0;
    private int count = 0;
    
    private readonly SemaphoreSlim mutex;
    private readonly SemaphoreSlim empty;
    private readonly SemaphoreSlim full;
    
    private readonly int totalItems;
    private int producedCount = 0;
    private int consumedCount = 0;
    private bool productionDone = false;
    private readonly object lockObj = new object();
    
    public Buffer(int size, int totalItems)
    {
        this.buffer = new int[size];
        this.totalItems = totalItems;
        this.mutex = new SemaphoreSlim(1);
        this.empty = new SemaphoreSlim(size);
        this.full = new SemaphoreSlim(0);
    }
    
    public bool Produce(int item, int producerId)
    {
        if (productionDone) return false;
        
        empty.Wait();
        mutex.Wait();
        
        try
        {
            if (productionDone || producedCount >= totalItems)
            {
                return false;
            }
            
            buffer[inPtr] = item;
            inPtr = (inPtr + 1) % buffer.Length;
            count++;
            producedCount++;
            
            Console.WriteLine($"[P{producerId}] Produced: {item,4} | Buffer: {count,2}/{buffer.Length} | Total produced: {producedCount,2}/{totalItems}");
            
            if (producedCount >= totalItems)
            {
                productionDone = true;
            }
        }
        finally
        {
            mutex.Release();
            full.Release();
        }
        
        return true;
    }
    
    public bool Consume(int consumerId)
    {
        full.Wait();
        mutex.Wait();
        
        int item;
        try
        {
            if (consumedCount >= totalItems)
            {
                return false;
            }
            
            item = buffer[outPtr];
            outPtr = (outPtr + 1) % buffer.Length;
            count--;
            consumedCount++;
            
            Console.WriteLine($"[C{consumerId}] Consumed: {item,4} | Buffer: {count,2}/{buffer.Length} | Total consumed: {consumedCount,2}/{totalItems}");
        }
        finally
        {
            mutex.Release();
            empty.Release();
        }
        
        return true;
    }
    
    public bool IsProductionDone() { lock (lockObj) { return productionDone; } }
    public bool IsConsumptionDone() { lock (lockObj) { return consumedCount >= totalItems; } }
    public int GetProducedCount() { lock (lockObj) { return producedCount; } }
    public int GetConsumedCount() { lock (lockObj) { return consumedCount; } }
}

// ============== КЛАС PRODUCER ==============
class Producer
{
    private readonly Buffer buffer;
    private readonly int id;
    private int produced = 0;
    
    public Producer(Buffer buffer, int id)
    {
        this.buffer = buffer;
        this.id = id;
    }
    
    public void Run()
    {
        var random = new Random();
        
        while (!buffer.IsProductionDone())
        {
            int item = id * 1000 + ++produced;
            if (!buffer.Produce(item, id)) break;
            Thread.Sleep(random.Next(50, 150));
        }
        
        Console.WriteLine($"[P{id}] Finished producing ({produced} items)");
    }
}

// ============== КЛАС CONSUMER ==============
class Consumer
{
    private readonly Buffer buffer;
    private readonly int id;
    private int consumed = 0;
    
    public Consumer(Buffer buffer, int id)
    {
        this.buffer = buffer;
        this.id = id;
    }
    
    public void Run()
    {
        var random = new Random();
        
        while (!buffer.IsConsumptionDone())
        {
            if (!buffer.Consume(id)) break;
            consumed++;
            Thread.Sleep(random.Next(100, 200));
        }
        
        Console.WriteLine($"[C{id}] Finished consuming ({consumed} items)");
    }
}
// ProducerConsumer.java
import java.util.concurrent.Semaphore;
import java.util.ArrayList;
import java.util.List;

public class ProducerConsumer {
    
    static class Buffer {
        private final int[] buffer;
        private int in = 0;
        private int out = 0;
        private int count = 0;
        
        private final Semaphore mutex;
        private final Semaphore empty;
        private final Semaphore full;
        
        private final int totalItems;
        private int producedCount = 0;
        private int consumedCount = 0;
        private boolean productionComplete = false;
        private boolean consumptionComplete = false;
        
        public Buffer(int size, int totalItems) {
            this.buffer = new int[size];
            this.totalItems = totalItems;
            this.mutex = new Semaphore(1);
            this.empty = new Semaphore(size);
            this.full = new Semaphore(0);
        }
        
        public boolean produce(int item, int producerId) throws InterruptedException {
            // Check if production is already complete
            if (productionComplete) {
                return false;
            }
            
            empty.acquire();
            mutex.acquire();
            
            // Double-check after acquiring locks
            if (productionComplete || producedCount >= totalItems) {
                mutex.release();
                empty.release();
                return false;
            }
            
            buffer[in] = item;
            in = (in + 1) % buffer.length;
            count++;
            producedCount++;
            
            System.out.printf("[P%d] Produced: %d | Buffer: %d/%d | Total produced: %d/%d%n",
                producerId, item, count, buffer.length, producedCount, totalItems);
            
            if (producedCount >= totalItems) {
                productionComplete = true;
            }
            
            mutex.release();
            full.release();
            return true;
        }
        
        public boolean consume(int consumerId) throws InterruptedException {
            if (consumptionComplete) {
                return false;
            }
            
            full.acquire();
            mutex.acquire();
            
            // Double-check after acquiring locks
            if (consumptionComplete || (consumedCount >= totalItems && count == 0)) {
                mutex.release();
                full.release();
                return false;
            }
            
            int item = buffer[out];
            out = (out + 1) % buffer.length;
            count--;
            consumedCount++;
            
            System.out.printf("[C%d] Consumed: %d | Buffer: %d/%d | Total consumed: %d/%d%n",
                consumerId, item, count, buffer.length, consumedCount, totalItems);
            
            if (consumedCount >= totalItems) {
                consumptionComplete = true;
            }
            
            mutex.release();
            empty.release();
            return true;
        }
        
        public synchronized boolean isProductionComplete() {
            return productionComplete || producedCount >= totalItems;
        }
        
        public synchronized boolean isConsumptionComplete() {
            return consumptionComplete || consumedCount >= totalItems;
        }
        
        public synchronized int getProducedCount() {
            return producedCount;
        }
        
        public synchronized int getConsumedCount() {
            return consumedCount;
        }
    }
    
    static class Producer extends Thread {
        private final Buffer buffer;
        private final int id;
        private int produced = 0;
        private volatile boolean running = true;
        
        public Producer(Buffer buffer, int id) {
            this.buffer = buffer;
            this.id = id;
        }
        
        @Override
        public void run() {
            while (running && !buffer.isProductionComplete()) {
                try {
                    int item = id * 1000 + (++produced);
                    if (!buffer.produce(item, id)) {
                        break;
                    }
                    Thread.sleep((long) (Math.random() * 100));
                } catch (InterruptedException e) {
                    break;
                }
            }
            System.out.printf("[P%d] Finished producing (%d items)%n", id, produced - 1);
        }
        
        public void stopProducer() {
            running = false;
            interrupt();
        }
    }
    
    static class Consumer extends Thread {
        private final Buffer buffer;
        private final int id;
        private int consumed = 0;
        private volatile boolean running = true;
        
        public Consumer(Buffer buffer, int id) {
            this.buffer = buffer;
            this.id = id;
        }
        
        @Override
        public void run() {
            while (running && !buffer.isConsumptionComplete()) {
                try {
                    if (!buffer.consume(id)) {
                        break;
                    }
                    consumed++;
                    Thread.sleep((long) (Math.random() * 150));
                } catch (InterruptedException e) {
                    break;
                }
            }
            System.out.printf("[C%d] Finished consuming (%d items)%n", id, consumed);
        }
        
        public void stopConsumer() {
            running = false;
            interrupt();
        }
    }
    
    public static void main(String[] args) {
        if (args.length < 4) {
            System.out.println("Usage: java ProducerConsumer <bufferSize> <totalItems> <numProducers> <numConsumers>");
            System.out.println();
            System.out.println("Examples:");
            System.out.println("  java ProducerConsumer 5 20 3 2");
            System.out.println("  java ProducerConsumer 10 30 4 3");
            System.out.println("  java ProducerConsumer 3 15 2 4");
            System.exit(1);
        }
        
        int bufferSize = Integer.parseInt(args[0]);
        int totalItems = Integer.parseInt(args[1]);
        int numProducers = Integer.parseInt(args[2]);
        int numConsumers = Integer.parseInt(args[3]);
        
        System.out.println("=== Producer-Consumer Problem (Java) ===");
        System.out.println("Buffer Size: " + bufferSize);
        System.out.println("Total Items: " + totalItems);
        System.out.println("Producers: " + numProducers);
        System.out.println("Consumers: " + numConsumers);
        System.out.println("========================================\n");
        
        Buffer buffer = new Buffer(bufferSize, totalItems);
        List<Producer> producers = new ArrayList<>();
        List<Consumer> consumers = new ArrayList<>();
        
        // Create and start producers
        for (int i = 0; i < numProducers; i++) {
            Producer p = new Producer(buffer, i + 1);
            producers.add(p);
            p.start();
        }
        
        // Create and start consumers
        for (int i = 0; i < numConsumers; i++) {
            Consumer c = new Consumer(buffer, i + 1);
            consumers.add(c);
            c.start();
        }
        
        // Wait for all threads to complete
        try {
            for (Producer p : producers) {
                p.join();
            }
            for (Consumer c : consumers) {
                c.join();
            }
        } catch (InterruptedException e) {
            e.printStackTrace();
        }
        
        System.out.println("\n=== All work completed! ===");
        System.out.printf("Total produced: %d, Total consumed: %d%n", 
            buffer.getProducedCount(), buffer.getConsumedCount());
    }
}
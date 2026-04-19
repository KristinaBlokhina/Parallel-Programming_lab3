with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line; use Ada.Command_Line;

procedure Main is

   type Buffer_Array is array (Positive range <>) of Integer;

   protected type Buffer_Type (Size : Positive) is
      entry Put (Item : in Integer);
      entry Get (Item : out Integer);
      procedure Stop;
      function Is_Stopped return Boolean;
   private
      Data : Buffer_Array (1 .. Size);
      In_Ptr : Positive := 1;
      Out_Ptr : Positive := 1;
      Count : Natural := 0;
      Stopped : Boolean := False;
   end Buffer_Type;

   protected body Buffer_Type is
      entry Put (Item : in Integer) when Count < Size and not Stopped is
      begin
         Data(In_Ptr) := Item;
         if In_Ptr = Size then
            In_Ptr := 1;
         else
            In_Ptr := In_Ptr + 1;
         end if;
         Count := Count + 1;
      end Put;

      entry Get (Item : out Integer) when Count > 0 is
      begin
         Item := Data(Out_Ptr);
         if Out_Ptr = Size then
            Out_Ptr := 1;
         else
            Out_Ptr := Out_Ptr + 1;
         end if;
         Count := Count - 1;
      end Get;

      procedure Stop is
      begin
         Stopped := True;
      end Stop;

      function Is_Stopped return Boolean is
      begin
         return Stopped;
      end Is_Stopped;
   end Buffer_Type;

   protected Counters is
      procedure Try_Add_Produced (Total : in Positive; Success : out Boolean);
      procedure Add_Consumed;
      function Get_Produced return Natural;
      function Get_Consumed return Natural;
      function Is_Production_Complete (Total : in Positive) return Boolean;
      function Is_Consumption_Complete (Total : in Positive) return Boolean;
   private
      Produced : Natural := 0;
      Consumed : Natural := 0;
   end Counters;

   protected body Counters is
      procedure Try_Add_Produced (Total : in Positive; Success : out Boolean) is
      begin
         if Produced < Total then
            Produced := Produced + 1;
            Success := True;
         else
            Success := False;
         end if;
      end Try_Add_Produced;

      procedure Add_Consumed is
      begin
         Consumed := Consumed + 1;
      end Add_Consumed;

      function Get_Produced return Natural is
      begin
         return Produced;
      end Get_Produced;

      function Get_Consumed return Natural is
      begin
         return Consumed;
      end Get_Consumed;

      function Is_Production_Complete (Total : in Positive) return Boolean is
      begin
         return Produced >= Total;
      end Is_Production_Complete;

      function Is_Consumption_Complete (Total : in Positive) return Boolean is
      begin
         return Consumed >= Total;
      end Is_Consumption_Complete;
   end Counters;

   task type Producer (Id : Positive; Buf : access Buffer_Type; Total : Positive);
   task body Producer is
      Local_Count : Natural := 0;
      Value : Integer;
      Success : Boolean;
   begin
      loop
         Counters.Try_Add_Produced(Total, Success);
         exit when not Success;

         Local_Count := Local_Count + 1;
         Value := Id * 1000 + Local_Count;

         Buf.Put(Value);

         Put_Line("[P" & Integer'Image(Id) & "] Produced:" &
                  Integer'Image(Value) & " | Total produced:" &
                  Integer'Image(Counters.Get_Produced) & "/" &
                  Integer'Image(Total));
         delay 0.01;
      end loop;

      Put_Line("[P" & Integer'Image(Id) & "] Finished producing (" &
               Integer'Image(Local_Count) & " items)");
   end Producer;

   task type Consumer (Id : Positive; Buf : access Buffer_Type; Total : Positive);
   task body Consumer is
      Local_Count : Natural := 0;
      Value : Integer;
   begin
      while not Counters.Is_Consumption_Complete(Total) loop
         Buf.Get(Value);
         Local_Count := Local_Count + 1;
         Counters.Add_Consumed;
         Put_Line("[C" & Integer'Image(Id) & "] Consumed:" &
                  Integer'Image(Value) & " | Total consumed:" &
                  Integer'Image(Counters.Get_Consumed) & "/" &
                  Integer'Image(Total));
         delay 0.015;
      end loop;
      Put_Line("[C" & Integer'Image(Id) & "] Finished consuming (" &
               Integer'Image(Local_Count) & " items)");
   end Consumer;

   Buffer_Size : Positive;
   Total_Items : Positive;
   Num_Producers : Positive;
   Num_Consumers : Positive;

   type Buffer_Access is access Buffer_Type;
   Shared_Buffer : Buffer_Access;

   procedure Parse_Arguments is
   begin
      if Argument_Count < 4 then
         Put_Line("Usage: ./main <bufferSize> <totalItems> <numProducers> <numConsumers>");
         Put_Line("");
         Put_Line("Examples:");
         Put_Line("  ./main 5 20 3 2");
         Put_Line("  ./main 10 30 4 3");
         Put_Line("  ./main 3 15 2 4");
         raise Constraint_Error;
      end if;

      Buffer_Size := Positive'Value(Argument(1));
      Total_Items := Positive'Value(Argument(2));
      Num_Producers := Positive'Value(Argument(3));
      Num_Consumers := Positive'Value(Argument(4));
   end Parse_Arguments;

   type Producer_Access is access Producer;
   type Consumer_Access is access Consumer;

   type Producer_Array is array (1 .. 10) of Producer_Access;
   type Consumer_Array is array (1 .. 10) of Consumer_Access;

   Producers : Producer_Array;
   Consumers : Consumer_Array;

begin
   Parse_Arguments;

   Put_Line("=== Producer-Consumer Problem (Ada) ===");
   Put_Line("Buffer Size:" & Integer'Image(Buffer_Size));
   Put_Line("Total Items:" & Integer'Image(Total_Items));
   Put_Line("Producers:" & Integer'Image(Num_Producers));
   Put_Line("Consumers:" & Integer'Image(Num_Consumers));
   Put_Line("=========================================");
   New_Line;

   Shared_Buffer := new Buffer_Type(Buffer_Size);

   for I in 1 .. Num_Producers loop
      Producers(I) := new Producer(I, Shared_Buffer, Total_Items);
   end loop;

   for I in 1 .. Num_Consumers loop
      Consumers(I) := new Consumer(I, Shared_Buffer, Total_Items);
   end loop;

   while not Counters.Is_Production_Complete(Total_Items) loop
      delay 0.1;
   end loop;

   Shared_Buffer.Stop;

   while not Counters.Is_Consumption_Complete(Total_Items) loop
      delay 0.1;
   end loop;

   New_Line;
   Put_Line("=== All work completed! ===");
   Put_Line("Total produced:" & Integer'Image(Counters.Get_Produced) &
            ", Total consumed:" & Integer'Image(Counters.Get_Consumed));

exception
   when Constraint_Error =>
      Put_Line("Invalid arguments provided");
end Main;

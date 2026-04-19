
with Ada.Text_IO; use Ada.Text_IO;

package body Bounded_PC is

   subtype Index_T is Positive range 1 .. Capacity;
   type Buffer_Array is array (Index_T) of Integer;

   protected Buffer is
      entry Write (Item : in Integer);
      entry Read (Item : out Integer);
      function Is_Empty return Boolean;
      function Is_Full return Boolean;
   private
      Buf         : Buffer_Array;
      Write_Index : Index_T := 1;
      Read_Index  : Index_T := 1;
      Count       : Natural := 0;
   end Buffer;

   protected body Buffer is
      entry Write (Item : in Integer) when Count < Capacity is
      begin
         Buf(Write_Index) := Item;
         Write_Index := (Write_Index mod Capacity) + 1;
         Count := Count + 1;
      end Write;

      entry Read (Item : out Integer) when Count > 0 is
      begin
         Item := Buf(Read_Index);
         Read_Index := (Read_Index mod Capacity) + 1;
         Count := Count - 1;
      end Read;

      function Is_Empty return Boolean is
      begin
         return Count = 0;
      end Is_Empty;

      function Is_Full return Boolean is
      begin
         return Count = Capacity;
      end Is_Full;
   end Buffer;

   protected State is
      procedure Increment_Produced;
      procedure Increment_Consumed;
      function Get_Produced return Natural;
      function Get_Consumed return Natural;
      function Is_Production_Done return Boolean;
      function Is_Consumption_Done return Boolean;
   private
      Produced_Count : Natural := 0;
      Consumed_Count : Natural := 0;
      Production_Done : Boolean := False;
   end State;

   protected body State is
      procedure Increment_Produced is
      begin
         if not Production_Done then
            Produced_Count := Produced_Count + 1;
            if Produced_Count >= Total_Items then
               Production_Done := True;
            end if;
         end if;
      end Increment_Produced;

      procedure Increment_Consumed is
      begin
         Consumed_Count := Consumed_Count + 1;
      end Increment_Consumed;

      function Get_Produced return Natural is
      begin
         return Produced_Count;
      end Get_Produced;

      function Get_Consumed return Natural is
      begin
         return Consumed_Count;
      end Get_Consumed;

      function Is_Production_Done return Boolean is
      begin
         return Production_Done;
      end Is_Production_Done;

      function Is_Consumption_Done return Boolean is
      begin
         return Consumed_Count >= Total_Items;
      end Is_Consumption_Done;
   end State;

   task body Producer is
      Value : Integer := 0;
      My_Id : Positive;
      Produced_Local : Natural := 0;
   begin
      accept Set_Id (Id : in Positive) do
         My_Id := Id;
      end Set_Id;

      loop
         select
            accept Stop;
            Put_Line("[P" & Integer'Image(My_Id) & "] Finished producing (" &
                     Integer'Image(Produced_Local) & " items)");
            exit;
         else
            exit when State.Is_Production_Done;

            if not State.Is_Production_Done then
               Value := Value + 1;
               Buffer.Write(My_Id * 1000 + Value);
               State.Increment_Produced;
               Produced_Local := Produced_Local + 1;

               Put_Line("[P" & Integer'Image(My_Id) & "] Produced:" &
                        Integer'Image(My_Id * 1000 + Value) &
                        " | Total produced:" & Integer'Image(State.Get_Produced) &
                        "/" & Integer'Image(Total_Items));
            end if;
         end select;
      end loop;
   end Producer;

   task body Consumer is
      Item : Integer;
      My_Id : Positive;
      Consumed_Local : Natural := 0;
   begin
      accept Set_Id (Id : in Positive) do
         My_Id := Id;
      end Set_Id;

      loop
         select
            accept Stop;
            Put_Line("[C" & Integer'Image(My_Id) & "] Finished consuming (" &
                     Integer'Image(Consumed_Local) & " items)");
            exit;
         else
            exit when State.Is_Consumption_Done and then Buffer.Is_Empty;

            if not State.Is_Consumption_Done then
               Buffer.Read(Item);
               State.Increment_Consumed;
               Consumed_Local := Consumed_Local + 1;

               Put_Line("[C" & Integer'Image(My_Id) & "] Consumed:" &
                        Integer'Image(Item) &
                        " | Total consumed:" & Integer'Image(State.Get_Consumed) &
                        "/" & Integer'Image(Total_Items));
            end if;
         end select;
      end loop;
   end Consumer;

   function Is_Production_Complete return Boolean is
   begin
      return State.Is_Production_Done;
   end Is_Production_Complete;

   function Is_Consumption_Complete return Boolean is
   begin
      return State.Is_Consumption_Done;
   end Is_Consumption_Complete;

   function Get_Produced_Count return Natural is
   begin
      return State.Get_Produced;
   end Get_Produced_Count;

   function Get_Consumed_Count return Natural is
   begin
      return State.Get_Consumed;
   end Get_Consumed_Count;

end Bounded_PC;

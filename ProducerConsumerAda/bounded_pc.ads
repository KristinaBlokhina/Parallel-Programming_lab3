
generic
   Capacity : Positive;
   Total_Items : Positive;
package Bounded_PC is

   task type Producer is
      entry Set_Id (Id : in Positive);
      entry Stop;
   end Producer;

   task type Consumer is
      entry Set_Id (Id : in Positive);
      entry Stop;
   end Consumer;

   function Is_Production_Complete return Boolean;
   function Is_Consumption_Complete return Boolean;
   function Get_Produced_Count return Natural;
   function Get_Consumed_Count return Natural;

end Bounded_PC;

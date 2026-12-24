`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09/13/2026 01:03:29 AM
// Design Name: 
// Module Name: Arithmetic_Logic_Unit
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module Arithmetic_Logic_Unit(
    input [3:0] ALU_Control,
    input [31:0] A, B,
    output reg [31:0] Result,
    output zero
    );
    
    
    wire [31:0] B_math, sum, and_wire, or_wire, xor_wire, sll_wire, srl_wire, sra_wire;
    wire slt, sltu;
    assign B_math = ALU_Control[0] ? ~B : B; //not B is subtracting
    assign sum = A + B_math + ALU_Control[0]; //carry in ALU Control 0 so if subtracting will add 1
    
    assign and_wire = A & B;
    assign or_wire = A | B;
    assign xor_wire = A ^ B;
    
    assign slt = sum[31] ^ ((sum[31] ^ A[31]) & (A[31] ^ B[31])); //SLT logic shows if A < B
    assign sltu = A < B;
    // which is true if (sum is negative) xor (we get overflow).
    // Logic from overflow flag is trimmed down since we know ALU_Control in the case that this is useful 
    
    assign sll_wire = A << B[4:0];
    assign srl_wire = A >> B[4:0];
    assign sra_wire = $signed(A) >>> B[4:0];
    
    always @(*) begin
        case (ALU_Control)
            4'b000: Result = sum;
            4'b001: Result = sum;
            4'b010: Result = and_wire;
            4'b011: Result = or_wire;
            4'b100: Result = xor_wire;
            4'b101: Result = {31'd0, slt};
            4'b110: Result = sll_wire;
            4'b1001: Result = srl_wire;
            4'b1000: Result = sra_wire;
            4'b1010: Result = {31'd0, sltu};
            default: Result = 32'd0;
        endcase
    end
    
    assign zero = (Result == 32'd0);
    
    
endmodule

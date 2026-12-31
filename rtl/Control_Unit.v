`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09/13/2026 03:37:00 PM
// Design Name: 
// Module Name: Control_Unit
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


module Control_Unit(
        input [31:0] instr,
        output MemWrite, ALUSrc, RegWrite,
        output [1:0] ResultSrc, ALUSrcA,
        output [2:0] ImmSrc,
        output [3:0] ALUControl,
        output branch, jump, jalr, halt
    );
    
    wire [1:0] ALUOp;
    
    Main_Decoder md (
        .op(instr[6:0]),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite),
        .ALUSrc(ALUSrc),
        .RegWrite(RegWrite),
        .Branch(branch),
        .ALUSrcA(ALUSrcA),
        .Jump(jump),
        .ImmSrc(ImmSrc),
        .ALUOp(ALUOp),
        .jalr(jalr),
        .halt(halt)
    );
        
    ALU_Decoder ad (
        .ALUOp(ALUOp),
        .op5(instr[5]),
        .funct3(instr[14:12]),
        .funct7(instr[30]),
        .ALUControl(ALUControl)
    );
    
    
endmodule

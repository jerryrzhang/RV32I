`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09/12/2026 06:08:57 PM
// Design Name: 
// Module Name: Top_Module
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


module Top_Module(
        input clk, rst
    );
    
    wire PCSrc, MemWrite, ALUSrc, RegWrite, zero;
    wire [1:0] ResultSrc;
    wire [2:0] ALUControl, ImmSrc;
    wire [31:0] instr;
    
    datapath dp (
        .clk(clk),
        .rst(rst),
        .RegWrite(RegWrite),
        .PCSrc(PCSrc),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite),
        .zero(zero),
        .instr(instr),
        .ALUSrc(ALUSrc),
        .ALUControl(ALUControl),
        .ImmSrc(ImmSrc)
    );
    
    Control_Unit cu (
        .instr(instr),
        .zero(zero),
        .PCSrc(PCSrc),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite),
        .RegWrite(RegWrite),
        .ALUSrc(ALUSrc),
        .ImmSrc(ImmSrc),
        .ALUControl(ALUControl)
    );
    
    
endmodule

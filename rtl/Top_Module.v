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
    
    wire MemWrite, ALUSrc, RegWrite;
    wire [1:0] ResultSrc, ALUSrcA;
    wire [2:0] ImmSrc;
    wire [3:0] ALUControl;
    wire [31:0] instr;
    wire branch, jump, jalr, halt;
    
    datapath dp (
        .clk(clk),
        .rst(rst),
        .RegWrite(RegWrite),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite),
        .instrD(instr),
        .ALUSrc(ALUSrc),
        .ALUSrcA(ALUSrcA),
        .ALUControl(ALUControl),
        .ImmSrc(ImmSrc),
        .branch(branch),
        .jump(jump),
        .jalr(jalr),
        .halt(halt)
    );
    
    Control_Unit cu (
        .instr(instr),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite),
        .RegWrite(RegWrite),
        .ALUSrc(ALUSrc),
        .ALUSrcA(ALUSrcA),
        .ImmSrc(ImmSrc),
        .ALUControl(ALUControl),
        .branch(branch),
        .jump(jump),
        .jalr(jalr),
        .halt(halt)
    );
    
    
endmodule

`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09/13/2026 02:04:46 PM
// Design Name: 
// Module Name: Data_Memory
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


module Data_Memory(
        input clk,
        input [9:0] A, // 1 address
        output [31:0] RD, // 1 outputs for read
        input [31:0] WD, // 1 input for write
        input [3:0] WEN // write enable
    );
    
    reg [31:0] mem [1023:0]; // 32 size 1024 words
    
    initial begin
        $readmemh("dmem.mem", mem);
    end

    assign RD = mem[A[9:0]]; // combinationally pull data from address
    
    always @(posedge clk) begin
        if (WEN[0]) mem[A[9:0]][7:0] <= WD[7:0];
        if (WEN[1]) mem[A[9:0]][15:8] <= WD[15:8];
        if (WEN[2]) mem[A[9:0]][23:16] <= WD[23:16];
        if (WEN[3]) mem[A[9:0]][31:24] <= WD[31:24];
    end

endmodule

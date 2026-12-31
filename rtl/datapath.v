`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09/13/2026 03:11:51 PM
// Design Name: 
// Module Name: datapath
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


module datapath(
        input clk, rst, 
        input RegWrite, ALUSrc, MemWrite, 
        input [1:0] ResultSrc, ALUSrcA,
        input [2:0] ImmSrc,
        input [3:0] ALUControl,
        input branch, jump, jalr, halt,
        output reg [31:0] instrD
    );

    wire zero;

    reg haltE, haltM, haltW;

    reg PCSrc, jalrE;

    reg [31:0] pcD;
    reg [31:0] pcNextD;
    reg [31:0] instrF;

    reg RegWriteE, ALUSrcE, MemWriteE, jumpE, branchE;
    reg [4:0] ReadAddressE;
    reg [31:0] pcE, immediateE, pcNextE;
    reg [2:0] funct3E;
    reg [1:0] ResultSrcE;
    reg [3:0] ALUControlE;
    reg [1:0] ALUSrcAE;

    reg [31:0] WriteDataM;
    reg [31:0] alu_resultM;
    reg [4:0] ReadAddressM;
    reg [31:0] pcNextM;
    reg [2:0] funct3M;
    reg RegWriteM, MemWriteM;
    reg [1:0] ResultSrcM;

    reg RegWriteW;
    reg [1:0] ResultSrcW;
    reg [31:0] alu_resultW, read_dmemW, pcNextW;
    reg [4:0] ReadAddressW; //its write address idk why hh calls it read address


    reg [4:0] ReadAddress1E, ReadAddress2E;

    wire stallF, stallD, flushE, flushD;
    wire lwStall;

    assign lwStall = ResultSrcE[0] && ((instrD[19:15] == ReadAddressE) || (instrD[24:20] == ReadAddressE));
    assign {stallF, stallD} = {2{lwStall}};
    assign flushE = PCSrc || lwStall;
    assign flushD = PCSrc;

    // Register layers
    
    always @(posedge clk) begin

        // Fetch/Decode
        if (~stallD) begin
            if (flushD) begin
                instrD <= 32'b0;
                pcD <= 32'b0;
                pcNextD <= 32'b0;
            end
            else begin
                instrD <= instrF;
                pcD <= pc;
                pcNextD <= pcPlus4; //temporary
            end
        end
        // Decode/Execute
        if (flushE) begin
            RegWriteE <= 1'b0;
            ALUSrcE <= 1'b0;
            ALUSrcAE <= 2'b0;
            MemWriteE <= 1'b0;
            jumpE <= 1'b0;
            branchE <= 1'b0;
            funct3E <= 3'b0;
            jalrE <= 0;
            haltE <= 0;

            ResultSrcE <= 2'b0;
            ALUControlE <= 4'b0;
            ReadAddressE <= 5'b0;
            read1E <= 32'b0;
            read2E <= 32'b0;
            pcE <= 32'b0;
            immediateE <= 32'b0;
            pcNextE <= 32'b0;
            ReadAddress1E <= 5'b0;
            ReadAddress2E <= 5'b0;

        end
        else begin
        // control
            RegWriteE <= RegWrite;
            ALUSrcE <= ALUSrc;
            ALUSrcAE <= ALUSrcA;
            MemWriteE <= MemWrite; 
            jumpE <= jump;
            branchE <= branch;
            ResultSrcE <= ResultSrc;
            ALUControlE <= ALUControl;
            funct3E <= instrD[14:12];
            jalrE <= jalr;
            haltE <= halt;
            // data
            ReadAddressE <= instrD[11:7];
            read1E <= read1;
            read2E <= read2;
            pcE <= pcD;
            immediateE <= immediate;
            pcNextE <= pcNextD;
            ReadAddress1E <= instrD[19:15];
            ReadAddress2E <= instrD[24:20];
        end 
        // Execute/Mem
        // control
        RegWriteM <= RegWriteE;
        MemWriteM <= MemWriteE; 
        ResultSrcM <= ResultSrcE;
        haltM <= haltE;
        // data
        
        alu_resultM <= alu_result;
        WriteDataM <= read2Forward;
        ReadAddressM <= ReadAddressE;
        pcNextM <= pcNextE;
        funct3M <= funct3E;

        haltW <= haltM;
        RegWriteW <= RegWriteM;
        ResultSrcW <= ResultSrcM;
        alu_resultW <= alu_resultM;
        read_dmemW <= read_dmem;
        pcNextW <= pcNextM;
        ReadAddressW <= ReadAddressM;


    end

    wire [31:0] pc, pcNext, pcPlus4, pcPlusImm;
    
    Program_Counter pc1 (
        .clk(clk),
        .rst(rst),
        .en(~stallF),
        .out(pc),
        .next(pcNext)
    );
    
    Instruction_Memory imem (
        .address(pc),
        .instruction(instrF)
    );
    
    wire [31:0] read1, read2;
    reg [31:0] read1E, read2E;
    reg [31:0] read1Forward, read2Forward;
    wire [31:0] rfWrite;
    reg [1:0] forwardControl1, forwardControl2;

    assign read1Forward = (forwardControl1 == 2'b1x) ? alu_resultM : (forwardControl1 == 2'b01 ? rfWrite : read1E); // mux with external control signal
    assign read2Forward = (forwardControl2 == 2'b1x) ? alu_resultM : (forwardControl2 == 2'b01 ? rfWrite : read2E); // mux with external control signal


    // rf_write is assigned lower in code
    
    Register_File rfile (
        .clk(clk),
        .A1(instrD[19:15]), //always register 1 when needed
        .A2(instrD[24:20]), //always register 2 when needed
        .A3(ReadAddressW), //always write register when needed
        .RD1(read1),
        .RD2(read2),
        .WD3(rfWrite),
        .WEN(RegWriteW) //external control signal
    );
    
    wire [31:0] immediate;
    
    Immediate_Extend imm (
        .src(instrD[31:7]),
        .sel(ImmSrc[2:0]), //external control signal
        .out(immediate)
    );
    
    assign pcPlusImm = pcE + immediateE;

    wire [31:0] rPlusImm;

    assign rPlusImm = ALUInputA + immediateE;
    
    assign pcPlus4 = pc + 4; //next word 
    
    always @(*) begin
        PCSrc = 1'b0;
        if (jumpE) PCSrc = 1'b1;
        else if (branchE) begin
            case (funct3E)
                3'b000: PCSrc = zero;
                3'b001: PCSrc = ~zero;
                3'b100: PCSrc = slt;
                3'b101: PCSrc = ~slt;
                3'b110: PCSrc = sltu;
                3'b111: PCSrc = ~sltu;
                default: PCSrc = 1'b0;
            endcase
        end
    end

    assign pcNext = (PCSrc ? (jalrE ? {rPlusImm[31:1], 1'b0} : pcPlusImm) : (halt ? pc :pcPlus4));
    
    
    
    
    wire [31:0] alu_result;
    wire [31:0] srcB;
    
    assign srcB = ALUSrcE ? immediateE : read2Forward; //mux with external control signal
    
    wire [31:0] ALUInputA;

    assign ALUInputA = (ALUSrcAE == 2'b00) ? read1Forward : (ALUSrcAE == 01) ? 32'b0 : pcE;

    wire slt, sltu;

    Arithmetic_Logic_Unit alu (
        .ALU_Control(ALUControlE), //external control signal
        .A(ALUInputA), //read1 is always srcA
        .B(srcB),
        .Result(alu_result),
        .zero(zero),
        .slt(slt),
        .sltu(sltu)
    );
    
    reg [31:0] read_dmem;
    wire [31:0] read_lw;
    wire [31:0] read_byte;
    wire [31:0] read_hw;
    
    reg [3:0] MemWriteMasked;
    reg [31:0] WriteDataMasked;

    always @(*) begin
        MemWriteMasked = 4'b0000; WriteDataMasked = WriteDataM;
        if (MemWriteM) begin
            case (funct3M)
                3'b010: begin // sw
                    MemWriteMasked = 4'b1111;
                    WriteDataMasked = WriteDataM;
                end
                3'b000: begin // sb
                    MemWriteMasked[alu_resultM[1:0]] = 1'b1;
                    WriteDataMasked = {4{WriteDataM[7:0]}};
                end
                3'b001: begin // sh
                    MemWriteMasked[alu_resultM[1:0]] = 1'b1;
                    MemWriteMasked[alu_resultM[1:0] + 1] = 1'b1;
                    WriteDataMasked = {2{WriteDataM[15:0]}};
                end
                default: begin
                    MemWriteMasked = 4'b0000;
                    WriteDataMasked = WriteDataM;
                end
            endcase
        end
    end

    Data_Memory dmem (
        .clk(clk),
        .A(alu_resultM[11:2]),
        .WEN(MemWriteMasked), 
        .WD(WriteDataMasked),
        .RD(read_lw)
    );

    assign read_byte = read_lw >> ((8 * alu_resultM[1:0]));
    assign read_hw = read_lw >> ((8 * alu_resultM[1:0]));

    always @(*) begin
        case (funct3M)
            3'b010: read_dmem = read_lw;
            3'b000: read_dmem = {{24{read_byte[7]}}, read_byte[7:0]}; // LB
            3'b100: read_dmem = {24'b0, read_byte[7:0]}; // LBU
            3'b001: read_dmem = {{16{read_hw[15]}}, read_hw[15:0]}; // LH
            3'b101: read_dmem = {16'b0, read_hw[15:0]}; // LHU
            default: read_dmem = read_lw;
        endcase
    end


    
    assign rfWrite = (ResultSrcW == 2'b1x) ? pcNextW : (ResultSrcW == 2'b01 ? read_dmemW : alu_resultW); // mux with external control signal
    
    always @(*) begin
        if (((ReadAddress1E == ReadAddressM) & RegWriteM ) & ReadAddress1E != 5'b0) forwardControl1 = 2'b10;
        else if (((ReadAddress1E == ReadAddressW) & RegWriteW ) & ReadAddress1E != 5'b0) forwardControl1 = 2'b01;
        else forwardControl1 = 2'b00;

        if (((ReadAddress2E == ReadAddressM) & RegWriteM ) & ReadAddress2E != 5'b0) forwardControl2 = 2'b10;
        else if (((ReadAddress2E == ReadAddressW) & RegWriteW ) & ReadAddress2E != 5'b0) forwardControl2 = 2'b01;
        else forwardControl2 = 2'b00;
    end

    
endmodule

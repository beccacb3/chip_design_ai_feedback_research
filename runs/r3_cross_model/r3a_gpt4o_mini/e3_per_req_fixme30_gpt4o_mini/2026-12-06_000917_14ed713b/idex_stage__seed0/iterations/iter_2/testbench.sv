`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clock;
    reg reset;
    reg ID_Flush;
    reg ID_Stall;
    reg EX_Stall;
    reg ID_Link;
    reg ID_RegDst;
    reg ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn;
    reg ID_Movz;
    reg ID_LLSC;
    reg ID_MemRead;
    reg ID_MemWrite;
    reg ID_MemByte;
    reg ID_MemHalf;
    reg ID_MemSignExtend;
    reg ID_Left;
    reg ID_Right;
    reg ID_RegWrite;
    reg ID_MemtoReg;
    reg ID_ReverseEndian;
    reg [4:0] ID_Rs;
    reg [4:0] ID_Rt;
    reg ID_WantRsByEX;
    reg ID_NeedRsByEX;
    reg ID_WantRtByEX;
    reg ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS;
    reg ID_Trap;
    reg ID_TrapCond;
    reg ID_EX_CanErr;
    reg ID_M_CanErr;
    reg [31:0] ID_ReadData1;
    reg [31:0] ID_ReadData2;
    reg [16:0] ID_SignExtImm;

    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn;
    wire EX_Movz;
    wire EX_LLSC;
    wire EX_MemRead;
    wire EX_MemWrite;
    wire EX_MemByte;
    wire EX_MemHalf;
    wire EX_MemSignExtend;
    wire EX_Left;
    wire EX_Right;
    wire EX_RegWrite;
    wire EX_MemtoReg;
    wire EX_ReverseEndian;
    wire [4:0] EX_Rs;
    wire [4:0] EX_Rt;
    wire EX_WantRsByEX;
    wire EX_NeedRsByEX;
    wire EX_WantRtByEX;
    wire EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS;
    wire EX_Trap;
    wire EX_TrapCond;
    wire EX_EX_CanErr;
    wire EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd;
    wire [4:0] EX_Shamt;

    // Instantiate the DUT
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_ALUSrcImm(ID_ALUSrcImm),
        .ID_ALUOp(ID_ALUOp),
        .ID_Movn(ID_Movn),
        .ID_Movz(ID_Movz),
        .ID_LLSC(ID_LLSC),
        .ID_MemRead(ID_MemRead),
        .ID_MemWrite(ID_MemWrite),
        .ID_MemByte(ID_MemByte),
        .ID_MemHalf(ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left(ID_Left),
        .ID_Right(ID_Right),
        .ID_RegWrite(ID_RegWrite),
        .ID_MemtoReg(ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_WantRsByEX(ID_WantRsByEX),
        .ID_NeedRsByEX(ID_NeedRsByEX),
        .ID_WantRtByEX(ID_WantRtByEX),
        .ID_NeedRtByEX(ID_NeedRtByEX),
        .ID_KernelMode(ID_KernelMode),
        .ID_RestartPC(ID_RestartPC),
        .ID_IsBDS(ID_IsBDS),
        .ID_Trap(ID_Trap),
        .ID_TrapCond(ID_TrapCond),
        .ID_EX_CanErr(ID_EX_CanErr),
        .ID_M_CanErr(ID_M_CanErr),
        .ID_ReadData1(ID_ReadData1),
        .ID_ReadData2(ID_ReadData2),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_Link(EX_Link),
        .EX_LinkRegDst(EX_LinkRegDst),
        .EX_ALUSrcImm(EX_ALUSrcImm),
        .EX_ALUOp(EX_ALUOp),
        .EX_Movn(EX_Movn),
        .EX_Movz(EX_Movz),
        .EX_LLSC(EX_LLSC),
        .EX_MemRead(EX_MemRead),
        .EX_MemWrite(EX_MemWrite),
        .EX_MemByte(EX_MemByte),
        .EX_MemHalf(EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left(EX_Left),
        .EX_Right(EX_Right),
        .EX_RegWrite(EX_RegWrite),
        .EX_MemtoReg(EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs(EX_Rs),
        .EX_Rt(EX_Rt),
        .EX_WantRsByEX(EX_WantRsByEX),
        .EX_NeedRsByEX(EX_NeedRsByEX),
        .EX_WantRtByEX(EX_WantRtByEX),
        .EX_NeedRtByEX(EX_NeedRtByEX),
        .EX_KernelMode(EX_KernelMode),
        .EX_RestartPC(EX_RestartPC),
        .EX_IsBDS(EX_IsBDS),
        .EX_Trap(EX_Trap),
        .EX_TrapCond(EX_TrapCond),
        .EX_EX_CanErr(EX_EX_CanErr),
        .EX_M_CanErr(EX_M_CanErr),
        .EX_ReadData1(EX_ReadData1),
        .EX_ReadData2(EX_ReadData2),
        .EX_SignExtImm(EX_SignExtImm),
        .EX_Rd(EX_Rd),
        .EX_Shamt(EX_Shamt)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize inputs
        reset = 0;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 0;
        ID_Movn = 0;
        ID_Movz = 0;
        ID_LLSC = 0;
        ID_MemRead = 0;
        ID_MemWrite = 0;
        ID_MemByte = 0;
        ID_MemHalf = 0;
        ID_MemSignExtend = 0;
        ID_Left = 0;
        ID_Right = 0;
        ID_RegWrite = 0;
        ID_MemtoReg = 0;
        ID_ReverseEndian = 0;
        ID_Rs = 0;
        ID_Rt = 0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 0;
        ID_ReadData2 = 0;
        ID_SignExtImm = 0;

        // Test reset active
        reset = 1;
        #(CLK_PERIOD);
        reset = 0;

        // Check outputs after reset
        check_outputs();

        // Test reset with stall
        reset = 1;
        ID_Stall = 1;
        #(CLK_PERIOD);
        reset = 0;
        #(CLK_PERIOD);
        check_outputs();

        // Test reset with flush
        reset = 1;
        ID_Flush = 1;
        #(CLK_PERIOD);
        reset = 0;
        #(CLK_PERIOD);
        check_outputs();

        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check outputs
    task check_outputs;
        begin
            // Check all outputs are zero after reset
            if (EX_Link !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Link should be 0 after reset"); end
            if (EX_ALUSrcImm !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm should be 0 after reset"); end
            if (EX_ALUOp !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp should be 0 after reset"); end
            if (EX_Movn !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movn should be 0 after reset"); end
            if (EX_Movz !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movz should be 0 after reset"); end
            if (EX_LLSC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LLSC should be 0 after reset"); end
            if (EX_MemRead !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemRead should be 0 after reset"); end
            if (EX_MemWrite !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemWrite should be 0 after reset"); end
            if (EX_MemByte !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemByte should be 0 after reset"); end
            if (EX_MemHalf !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemHalf should be 0 after reset"); end
            if (EX_MemSignExtend !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemSignExtend should be 0 after reset"); end
            if (EX_Left !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Left should be 0 after reset"); end
            if (EX_Right !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Right should be 0 after reset"); end
            if (EX_RegWrite !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RegWrite should be 0 after reset"); end
            if (EX_MemtoReg !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemtoReg should be 0 after reset"); end
            if (EX_ReverseEndian !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReverseEndian should be 0 after reset"); end
            if (EX_Rs !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rs should be 0 after reset"); end
            if (EX_Rt !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rt should be 0 after reset"); end
            if (EX_WantRsByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX should be 0 after reset"); end
            if (EX_NeedRsByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX should be 0 after reset"); end
            if (EX_WantRtByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX should be 0 after reset"); end
            if (EX_NeedRtByEX !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX should be 0 after reset"); end
            if (EX_KernelMode !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode should be 0 after reset"); end
            if (EX_RestartPC !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC should be 0 after reset"); end
            if (EX_IsBDS !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS should be 0 after reset"); end
            if (EX_Trap !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Trap should be 0 after reset"); end
            if (EX_TrapCond !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond should be 0 after reset"); end
            if (EX_EX_CanErr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr should be 0 after reset"); end
            if (EX_M_CanErr !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr should be 0 after reset"); end
            if (EX_ReadData1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 should be 0 after reset"); end
            if (EX_ReadData2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 should be 0 after reset"); end
            if (EX_SignExtImm !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm should be 0 after reset"); end
            if (EX_Rd !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rd should be 0 after reset"); end
            if (EX_Shamt !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Shamt should be 0 after reset"); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_NORMAL_PASS_THROUGH =====
module tb_REQ_NORMAL_PASS_THROUGH;
    reg __req_done = 1'b0;

    // Parameters
    localparam WIDTH = 32;
    localparam CTRL_WIDTH = 17;

    // DUT Signals
    reg clock;
    reg reset;
    reg ID_Flush;
    reg ID_Stall;
    reg EX_Stall;
    reg ID_Link;
    reg ID_RegDst;
    reg ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn;
    reg ID_Movz;
    reg ID_LLSC;
    reg ID_MemRead;
    reg ID_MemWrite;
    reg ID_MemByte;
    reg ID_MemHalf;
    reg ID_MemSignExtend;
    reg ID_Left;
    reg ID_Right;
    reg ID_RegWrite;
    reg ID_MemtoReg;
    reg ID_ReverseEndian;
    reg [4:0] ID_Rs;
    reg [4:0] ID_Rt;
    reg ID_WantRsByEX;
    reg ID_NeedRsByEX;
    reg ID_WantRtByEX;
    reg ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS;
    reg ID_Trap;
    reg ID_TrapCond;
    reg ID_EX_CanErr;
    reg ID_M_CanErr;
    reg [31:0] ID_ReadData1;
    reg [31:0] ID_ReadData2;
    reg [16:0] ID_SignExtImm;

    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn;
    wire EX_Movz;
    wire EX_LLSC;
    wire EX_MemRead;
    wire EX_MemWrite;
    wire EX_MemByte;
    wire EX_MemHalf;
    wire EX_MemSignExtend;
    wire EX_Left;
    wire EX_Right;
    wire EX_RegWrite;
    wire EX_MemtoReg;
    wire EX_ReverseEndian;
    wire [4:0] EX_Rs;
    wire [4:0] EX_Rt;
    wire EX_WantRsByEX;
    wire EX_NeedRsByEX;
    wire EX_WantRtByEX;
    wire EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS;
    wire EX_Trap;
    wire EX_TrapCond;
    wire EX_EX_CanErr;
    wire EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd;
    wire [4:0] EX_Shamt;

    // Instantiate the DUT
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_ALUSrcImm(ID_ALUSrcImm),
        .ID_ALUOp(ID_ALUOp),
        .ID_Movn(ID_Movn),
        .ID_Movz(ID_Movz),
        .ID_LLSC(ID_LLSC),
        .ID_MemRead(ID_MemRead),
        .ID_MemWrite(ID_MemWrite),
        .ID_MemByte(ID_MemByte),
        .ID_MemHalf(ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left(ID_Left),
        .ID_Right(ID_Right),
        .ID_RegWrite(ID_RegWrite),
        .ID_MemtoReg(ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_WantRsByEX(ID_WantRsByEX),
        .ID_NeedRsByEX(ID_NeedRsByEX),
        .ID_WantRtByEX(ID_WantRtByEX),
        .ID_NeedRtByEX(ID_NeedRtByEX),
        .ID_KernelMode(ID_KernelMode),
        .ID_RestartPC(ID_RestartPC),
        .ID_IsBDS(ID_IsBDS),
        .ID_Trap(ID_Trap),
        .ID_TrapCond(ID_TrapCond),
        .ID_EX_CanErr(ID_EX_CanErr),
        .ID_M_CanErr(ID_M_CanErr),
        .ID_ReadData1(ID_ReadData1),
        .ID_ReadData2(ID_ReadData2),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_Link(EX_Link),
        .EX_LinkRegDst(EX_LinkRegDst),
        .EX_ALUSrcImm(EX_ALUSrcImm),
        .EX_ALUOp(EX_ALUOp),
        .EX_Movn(EX_Movn),
        .EX_Movz(EX_Movz),
        .EX_LLSC(EX_LLSC),
        .EX_MemRead(EX_MemRead),
        .EX_MemWrite(EX_MemWrite),
        .EX_MemByte(EX_MemByte),
        .EX_MemHalf(EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left(EX_Left),
        .EX_Right(EX_Right),
        .EX_RegWrite(EX_RegWrite),
        .EX_MemtoReg(EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs(EX_Rs),
        .EX_Rt(EX_Rt),
        .EX_WantRsByEX(EX_WantRsByEX),
        .EX_NeedRsByEX(EX_NeedRsByEX),
        .EX_WantRtByEX(EX_WantRtByEX),
        .EX_NeedRtByEX(EX_NeedRtByEX),
        .EX_KernelMode(EX_KernelMode),
        .EX_RestartPC(EX_RestartPC),
        .EX_IsBDS(EX_IsBDS),
        .EX_Trap(EX_Trap),
        .EX_TrapCond(EX_TrapCond),
        .EX_EX_CanErr(EX_EX_CanErr),
        .EX_M_CanErr(EX_M_CanErr),
        .EX_ReadData1(EX_ReadData1),
        .EX_ReadData2(EX_ReadData2),
        .EX_SignExtImm(EX_SignExtImm),
        .EX_Rd(EX_Rd),
        .EX_Shamt(EX_Shamt)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock; // 10 time units period
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 5'b00000;
        ID_Movn = 0;
        ID_Movz = 0;
        ID_LLSC = 0;
        ID_MemRead = 0;
        ID_MemWrite = 0;
        ID_MemByte = 0;
        ID_MemHalf = 0;
        ID_MemSignExtend = 0;
        ID_Left = 0;
        ID_Right = 0;
        ID_RegWrite = 0;
        ID_MemtoReg = 0;
        ID_ReverseEndian = 0;
        ID_Rs = 5'b00000;
        ID_Rt = 5'b00001;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 32'h00000000;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 32'h00000001;
        ID_ReadData2 = 32'h00000002;
        ID_SignExtImm = 17'b00000000000000000;

        // Release reset
        #10 reset = 0;

        // Normal operation test
        #10;
        check_outputs();

        // Normal operation with data
        ID_ReadData1 = 32'h00000003;
        ID_ReadData2 = 32'h00000004;
        #10;
        check_outputs();

        // Normal operation with control signals
        ID_RegWrite = 1;
        ID_MemRead = 1;
        #10;
        check_outputs();

        // End of tests
        $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check outputs
    task check_outputs;
        begin
            if (EX_Link !== ID_Link) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Link mismatch"); end
            if (EX_ALUSrcImm !== ID_ALUSrcImm) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ALUSrcImm mismatch"); end
            if (EX_ALUOp !== ID_ALUOp) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ALUOp mismatch"); end
            if (EX_Movn !== ID_Movn) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Movn mismatch"); end
            if (EX_Movz !== ID_Movz) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Movz mismatch"); end
            if (EX_LLSC !== ID_LLSC) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_LLSC mismatch"); end
            if (EX_MemRead !== ID_MemRead) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemRead mismatch"); end
            if (EX_MemWrite !== ID_MemWrite) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemWrite mismatch"); end
            if (EX_MemByte !== ID_MemByte) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemByte mismatch"); end
            if (EX_MemHalf !== ID_MemHalf) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemHalf mismatch"); end
            if (EX_MemSignExtend !== ID_MemSignExtend) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemSignExtend mismatch"); end
            if (EX_Left !== ID_Left) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Left mismatch"); end
            if (EX_Right !== ID_Right) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Right mismatch"); end
            if (EX_RegWrite !== ID_RegWrite) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_RegWrite mismatch"); end
            if (EX_MemtoReg !== ID_MemtoReg) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemtoReg mismatch"); end
            if (EX_ReverseEndian !== ID_ReverseEndian) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReverseEndian mismatch"); end
            if (EX_Rs !== ID_Rs) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Rs mismatch"); end
            if (EX_Rt !== ID_Rt) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Rt mismatch"); end
            if (EX_WantRsByEX !== ID_WantRsByEX) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_WantRsByEX mismatch"); end
            if (EX_NeedRsByEX !== ID_NeedRsByEX) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_NeedRsByEX mismatch"); end
            if (EX_WantRtByEX !== ID_WantRtByEX) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_WantRtByEX mismatch"); end
            if (EX_NeedRtByEX !== ID_NeedRtByEX) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_NeedRtByEX mismatch"); end
            if (EX_KernelMode !== ID_KernelMode) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_KernelMode mismatch"); end
            if (EX_RestartPC !== ID_RestartPC) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_RestartPC mismatch"); end
            if (EX_IsBDS !== ID_IsBDS) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_IsBDS mismatch"); end
            if (EX_Trap !== ID_Trap) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Trap mismatch"); end
            if (EX_TrapCond !== ID_TrapCond) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_TrapCond mismatch"); end
            if (EX_EX_CanErr !== ID_EX_CanErr) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_EX_CanErr mismatch"); end
            if (EX_M_CanErr !== ID_M_CanErr) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_M_CanErr mismatch"); end
            if (EX_ReadData1 !== ID_ReadData1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReadData1 mismatch"); end
            if (EX_ReadData2 !== ID_ReadData2) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReadData2 mismatch"); end
            if (EX_SignExtImm !== {15'b0, ID_SignExtImm}) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_SignExtImm mismatch"); end
            // EX_Rd and EX_Shamt checks can be added based on specific logic
        end
    endtask

endmodule

// ===== Requirement Group: REQ_LINK_REG_DST =====
module tb_REQ_LINK_REG_DST;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clock;
    reg reset;
    reg ID_Flush;
    reg ID_Stall;
    reg EX_Stall;
    reg ID_Link;
    reg ID_RegDst;
    reg [4:0] ID_Rs;
    reg [4:0] ID_Rt;
    reg [16:0] ID_SignExtImm;
    
    wire [1:0] EX_LinkRegDst;

    // Instantiate the DUT
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_LinkRegDst(EX_LinkRegDst)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_Rs = 5'b00000;
        ID_Rt = 5'b00000;
        ID_SignExtImm = 17'b0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test case 1: Link operation
        ID_Link = 1;
        ID_RegDst = 0; // rt destination
        #(CLK_PERIOD);
        if (EX_LinkRegDst !== 2'b10) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] Expected EX_LinkRegDst to be 2'b10 for link operation"); end

        // Test case 2: rd destination
        ID_Link = 0;
        ID_RegDst = 1; // rd destination
        #(CLK_PERIOD);
        if (EX_LinkRegDst !== 2'b01) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] Expected EX_LinkRegDst to be 2'b01 for rd destination"); end

        // Test case 3: rt destination
        ID_RegDst = 0; // rt destination
        #(CLK_PERIOD);
        if (EX_LinkRegDst !== 2'b00) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] Expected EX_LinkRegDst to be 2'b00 for rt destination"); end

        // End of tests
        $display("PASS: [REQ_LINK_REG_DST]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_NORMAL_PASS_THROUGH u_REQ_NORMAL_PASS_THROUGH();
    tb_REQ_LINK_REG_DST u_REQ_LINK_REG_DST();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_NORMAL_PASS_THROUGH.__req_done && u_REQ_LINK_REG_DST.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule

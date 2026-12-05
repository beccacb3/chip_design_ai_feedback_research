module tb_REQ_ID_STALL_OR_FLUSH;

    // Parameters
    localparam WIDTH = 32;
    localparam CTRL_WIDTH = 5;

    // DUT signals
    reg clock;
    reg reset;
    reg ID_Flush;
    reg ID_Stall;
    reg EX_Stall;
    reg ID_Link;
    reg ID_RegDst;
    reg ID_ALUSrcImm;
    reg [CTRL_WIDTH-1:0] ID_ALUOp;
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
    wire [CTRL_WIDTH-1:0] EX_ALUOp;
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

        // Reset DUT
        #10 reset = 0;
        #10 reset = 1;

        // Test ID_Stall
        ID_Stall = 1;
        ID_ALUOp = 5'b10101; // Example ALU operation
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hBAADF00D;
        #10;

        // Check outputs after stall
        if (EX_ALUOp !== 5'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ALUOp should be cleared on ID_Stall");
        if (EX_ReadData1 !== 32'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData1 should be cleared on ID_Stall");
        if (EX_ReadData2 !== 32'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData2 should be cleared on ID_Stall");
        if (EX_RegWrite !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RegWrite should be cleared on ID_Stall");

        // Test ID_Flush
        ID_Stall = 0;
        ID_Flush = 1;
        ID_ALUOp = 5'b10101; // Example ALU operation
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hBAADF00D;
        #10;

        // Check outputs after flush
        if (EX_ALUOp !== 5'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ALUOp should be cleared on ID_Flush");
        if (EX_ReadData1 !== 32'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData1 should be cleared on ID_Flush");
        if (EX_ReadData2 !== 32'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData2 should be cleared on ID_Flush");
        if (EX_RegWrite !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RegWrite should be cleared on ID_Flush");

        // Test ID_Stall with ALUOp
        ID_Flush = 0;
        ID_Stall = 1;
        ID_ALUOp = 5'b10101; // Example ALU operation
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hBAADF00D;
        #10;

        // Check outputs after stall
        if (EX_ALUOp !== 5'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ALUOp should be cleared on ID_Stall with ALUOp");
        if (EX_ReadData1 !== 32'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData1 should be cleared on ID_Stall with ALUOp");
        if (EX_ReadData2 !== 32'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData2 should be cleared on ID_Stall with ALUOp");
        if (EX_RegWrite !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RegWrite should be cleared on ID_Stall with ALUOp");

        // Test ID_Flush with MemRead
        ID_Stall = 0;
        ID_Flush = 1;
        ID_MemRead = 1;
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hBAADF00D;
        #10;

        // Check outputs after flush
        if (EX_MemRead !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemRead should be cleared on ID_Flush with MemRead");
        if (EX_ReadData1 !== 32'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData1 should be cleared on ID_Flush with MemRead");
        if (EX_ReadData2 !== 32'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData2 should be cleared on ID_Flush with MemRead");
        if (EX_RegWrite !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RegWrite should be cleared on ID_Flush with MemRead");

        // Test stall with register write
        ID_Flush = 0;
        ID_Stall = 1;
        ID_RegWrite = 1;
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hBAADF00D;
        #10;

        // Check outputs after stall
        if (EX_RegWrite !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RegWrite should be cleared on stall with register write");

        // Test flush with memory write
        ID_Stall = 0;
        ID_Flush = 1;
        ID_MemWrite = 1;
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hBAADF00D;
        #10;

        // Check outputs after flush
        if (EX_MemWrite !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemWrite should be cleared on flush with memory write");

        // If all tests pass
        $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
        $finish;
    end

endmodule

module tb_REQ_EX_STALL;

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
        ID_ReadData1 = 32'h00000000;
        ID_ReadData2 = 32'h00000001;
        ID_SignExtImm = 17'b00000000000000000;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Sample expected values before asserting EX_Stall
        #(CLK_PERIOD);
        check_outputs(); // Check initial state

        // Test case 1: EX_Stall active
        ID_Stall = 0;
        EX_Stall = 1;
        #(CLK_PERIOD);
        check_outputs();

        // Test case 2: EX_Stall with ID_Stall
        ID_Stall = 1;
        EX_Stall = 1;
        #(CLK_PERIOD);
        check_outputs();

        // Test case 3: EX_Stall with ID_Flush
        ID_Flush = 1;
        EX_Stall = 1;
        #(CLK_PERIOD);
        check_outputs();

        // Test case 4: Stall with changed operand
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 1;
        ID_ReadData1 = 32'h00000002; // Change operand
        #(CLK_PERIOD);
        check_outputs();

        // End of tests
        $display("PASS: [REQ_EX_STALL]");
        $finish;
    end

    // Task to check outputs
    task check_outputs;
        reg [4:0] expected_EX_Rd;
        begin
            // Capture expected values before checking
            expected_EX_Rd = ID_Rt; // Capture ID_Rt for EX_Rd comparison

            // Check if outputs are held during EX_Stall
            if (EX_Link !== ID_Link) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Link mismatch during EX_Stall");
            if (EX_ALUSrcImm !== ID_ALUSrcImm) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_ALUSrcImm mismatch during EX_Stall");
            if (EX_ALUOp !== ID_ALUOp) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_ALUOp mismatch during EX_Stall");
            if (EX_Movn !== ID_Movn) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Movn mismatch during EX_Stall");
            if (EX_Movz !== ID_Movz) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Movz mismatch during EX_Stall");
            if (EX_LLSC !== ID_LLSC) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_LLSC mismatch during EX_Stall");
            if (EX_MemRead !== ID_MemRead) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemRead mismatch during EX_Stall");
            if (EX_MemWrite !== ID_MemWrite) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemWrite mismatch during EX_Stall");
            if (EX_MemByte !== ID_MemByte) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemByte mismatch during EX_Stall");
            if (EX_MemHalf !== ID_MemHalf) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemHalf mismatch during EX_Stall");
            if (EX_MemSignExtend !== ID_MemSignExtend) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemSignExtend mismatch during EX_Stall");
            if (EX_Left !== ID_Left) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Left mismatch during EX_Stall");
            if (EX_Right !== ID_Right) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Right mismatch during EX_Stall");
            if (EX_RegWrite !== ID_RegWrite) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_RegWrite mismatch during EX_Stall");
            if (EX_MemtoReg !== ID_MemtoReg) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemtoReg mismatch during EX_Stall");
            if (EX_ReverseEndian !== ID_ReverseEndian) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReverseEndian mismatch during EX_Stall");
            if (EX_Rs !== ID_Rs) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rs mismatch during EX_Stall");
            if (EX_Rt !== ID_Rt) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rt mismatch during EX_Stall");
            if (EX_WantRsByEX !== ID_WantRsByEX) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_WantRsByEX mismatch during EX_Stall");
            if (EX_NeedRsByEX !== ID_NeedRsByEX) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_NeedRsByEX mismatch during EX_Stall");
            if (EX_WantRtByEX !== ID_WantRtByEX) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_WantRtByEX mismatch during EX_Stall");
            if (EX_NeedRtByEX !== ID_NeedRtByEX) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_NeedRtByEX mismatch during EX_Stall");
            if (EX_KernelMode !== ID_KernelMode) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_KernelMode mismatch during EX_Stall");
            if (EX_RestartPC !== ID_RestartPC) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_RestartPC mismatch during EX_Stall");
            if (EX_IsBDS !== ID_IsBDS) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_IsBDS mismatch during EX_Stall");
            if (EX_Trap !== ID_Trap) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Trap mismatch during EX_Stall");
            if (EX_TrapCond !== ID_TrapCond) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_TrapCond mismatch during EX_Stall");
            if (EX_EX_CanErr !== ID_EX_CanErr) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_EX_CanErr mismatch during EX_Stall");
            if (EX_M_CanErr !== ID_M_CanErr) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_M_CanErr mismatch during EX_Stall");
            if (EX_ReadData1 !== ID_ReadData1) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReadData1 mismatch during EX_Stall");
            if (EX_ReadData2 !== ID_ReadData2) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReadData2 mismatch during EX_Stall");
            if (EX_SignExtImm !== {15'b0, ID_SignExtImm}) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_SignExtImm mismatch during EX_Stall");
            if (EX_Rd !== expected_EX_Rd) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rd mismatch during EX_Stall");
            if (EX_Shamt !== 5'b00000) 
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_Shamt mismatch during EX_Stall");
        end
    endtask

endmodule

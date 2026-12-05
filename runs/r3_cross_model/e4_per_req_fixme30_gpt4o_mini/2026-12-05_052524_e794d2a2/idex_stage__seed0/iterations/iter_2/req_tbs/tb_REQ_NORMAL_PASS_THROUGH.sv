module tb_REQ_NORMAL_PASS_THROUGH;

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
        forever #5 clock = ~clock; // 10 time units clock period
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
        $finish;
    end

    // Task to check outputs against expected values
    task check_outputs;
        begin
            if (reset) begin
                assert_outputs(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
            end else begin
                assert_outputs(ID_Link, ID_RegDst, ID_ALUSrcImm, ID_ALUOp, ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian, ID_Rs, ID_Rt, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX, ID_KernelMode, ID_RestartPC, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr, ID_ReadData1, ID_ReadData2, ID_SignExtImm);
            end
        end
    endtask

    // Task to assert outputs
    task assert_outputs(
        input reg expected_EX_Link,
        input reg expected_EX_RegDst,
        input reg expected_EX_ALUSrcImm,
        input reg [4:0] expected_EX_ALUOp,
        input reg expected_EX_Movn,
        input reg expected_EX_Movz,
        input reg expected_EX_LLSC,
        input reg expected_EX_MemRead,
        input reg expected_EX_MemWrite,
        input reg expected_EX_MemByte,
        input reg expected_EX_MemHalf,
        input reg expected_EX_MemSignExtend,
        input reg expected_EX_Left,
        input reg expected_EX_Right,
        input reg expected_EX_RegWrite,
        input reg expected_EX_MemtoReg,
        input reg expected_EX_ReverseEndian,
        input reg [4:0] expected_EX_Rs,
        input reg [4:0] expected_EX_Rt,
        input reg expected_EX_WantRsByEX,
        input reg expected_EX_NeedRsByEX,
        input reg expected_EX_WantRtByEX,
        input reg expected_EX_NeedRtByEX,
        input reg expected_EX_KernelMode,
        input reg [31:0] expected_EX_RestartPC,
        input reg expected_EX_IsBDS,
        input reg expected_EX_Trap,
        input reg expected_EX_TrapCond,
        input reg expected_EX_EX_CanErr,
        input reg expected_EX_M_CanErr,
        input reg [31:0] expected_EX_ReadData1,
        input reg [31:0] expected_EX_ReadData2,
        input reg [16:0] expected_EX_SignExtImm
    );
        begin
            if (EX_Link !== expected_EX_Link) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Link mismatch");
            if (EX_LinkRegDst !== {expected_EX_RegDst, expected_EX_RegDst}) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_LinkRegDst mismatch");
            if (EX_ALUSrcImm !== expected_EX_ALUSrcImm) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ALUSrcImm mismatch");
            if (EX_ALUOp !== expected_EX_ALUOp) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ALUOp mismatch");
            if (EX_Movn !== expected_EX_Movn) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Movn mismatch");
            if (EX_Movz !== expected_EX_Movz) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Movz mismatch");
            if (EX_LLSC !== expected_EX_LLSC) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_LLSC mismatch");
            if (EX_MemRead !== expected_EX_MemRead) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemRead mismatch");
            if (EX_MemWrite !== expected_EX_MemWrite) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemWrite mismatch");
            if (EX_MemByte !== expected_EX_MemByte) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemByte mismatch");
            if (EX_MemHalf !== expected_EX_MemHalf) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemHalf mismatch");
            if (EX_MemSignExtend !== expected_EX_MemSignExtend) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemSignExtend mismatch");
            if (EX_Left !== expected_EX_Left) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Left mismatch");
            if (EX_Right !== expected_EX_Right) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Right mismatch");
            if (EX_RegWrite !== expected_EX_RegWrite) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_RegWrite mismatch");
            if (EX_MemtoReg !== expected_EX_MemtoReg) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_MemtoReg mismatch");
            if (EX_ReverseEndian !== expected_EX_ReverseEndian) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReverseEndian mismatch");
            if (EX_Rs !== expected_EX_Rs) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Rs mismatch");
            if (EX_Rt !== expected_EX_Rt) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Rt mismatch");
            if (EX_WantRsByEX !== expected_EX_WantRsByEX) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_WantRsByEX mismatch");
            if (EX_NeedRsByEX !== expected_EX_NeedRsByEX) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_NeedRsByEX mismatch");
            if (EX_WantRtByEX !== expected_EX_WantRtByEX) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_WantRtByEX mismatch");
            if (EX_NeedRtByEX !== expected_EX_NeedRtByEX) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_NeedRtByEX mismatch");
            if (EX_KernelMode !== expected_EX_KernelMode) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_KernelMode mismatch");
            if (EX_RestartPC !== expected_EX_RestartPC) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_RestartPC mismatch");
            if (EX_IsBDS !== expected_EX_IsBDS) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_IsBDS mismatch");
            if (EX_Trap !== expected_EX_Trap) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_Trap mismatch");
            if (EX_TrapCond !== expected_EX_TrapCond) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_TrapCond mismatch");
            if (EX_EX_CanErr !== expected_EX_EX_CanErr) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_EX_CanErr mismatch");
            if (EX_M_CanErr !== expected_EX_M_CanErr) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_M_CanErr mismatch");
            if (EX_ReadData1 !== expected_EX_ReadData1) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReadData1 mismatch");
            if (EX_ReadData2 !== expected_EX_ReadData2) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_ReadData2 mismatch");
            if (EX_SignExtImm !== {expected_EX_SignExtImm, 15'b0}) 
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] EX_SignExtImm mismatch");
        end
    endtask

endmodule

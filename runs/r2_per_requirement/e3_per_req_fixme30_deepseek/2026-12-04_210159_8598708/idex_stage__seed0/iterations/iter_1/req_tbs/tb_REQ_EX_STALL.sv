module tb_REQ_EX_STALL;
    // DUT signals
    logic clock;
    logic reset;
    logic ID_Flush, ID_Stall, EX_Stall;
    logic ID_Link, ID_RegDst, ID_ALUSrcImm;
    logic [4:0] ID_ALUOp;
    logic ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
    logic ID_MemByte, ID_MemHalf, ID_MemSignExtend;
    logic ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
    logic [4:0] ID_Rs, ID_Rt;
    logic ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
    logic ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
    logic [31:0] ID_ReadData1, ID_ReadData2;
    logic [16:0] ID_SignExtImm;
    
    // DUT outputs
    logic EX_Link;
    logic [1:0] EX_LinkRegDst;
    logic EX_ALUSrcImm;
    logic [4:0] EX_ALUOp;
    logic EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
    logic EX_MemByte, EX_MemHalf, EX_MemSignExtend;
    logic EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    logic [4:0] EX_Rs, EX_Rt;
    logic EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    logic EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
    logic [31:0] EX_ReadData1, EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0] EX_Rd, EX_Shamt;
    
    // Expected values
    logic exp_EX_Link, exp_EX_ALUSrcImm;
    logic [4:0] exp_EX_ALUOp;
    logic exp_EX_Movn, exp_EX_Movz, exp_EX_LLSC, exp_EX_MemRead, exp_EX_MemWrite;
    logic exp_EX_MemByte, exp_EX_MemHalf, exp_EX_MemSignExtend;
    logic exp_EX_Left, exp_EX_Right, exp_EX_RegWrite, exp_EX_MemtoReg, exp_EX_ReverseEndian;
    logic [4:0] exp_EX_Rs, exp_EX_Rt;
    logic exp_EX_WantRsByEX, exp_EX_NeedRsByEX, exp_EX_WantRtByEX, exp_EX_NeedRtByEX;
    logic exp_EX_KernelMode;
    logic [31:0] exp_EX_RestartPC;
    logic exp_EX_IsBDS, exp_EX_Trap, exp_EX_TrapCond, exp_EX_EX_CanErr, exp_EX_M_CanErr;
    logic [31:0] exp_EX_ReadData1, exp_EX_ReadData2;
    logic [31:0] exp_EX_SignExtImm;
    logic [4:0] exp_EX_Rd, exp_EX_Shamt;
    
    // DUT instantiation
    IDEX_Stage dut(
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
        forever #5 clock = ~clock;
    end
    
    // Task to apply reset
    task apply_reset();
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
        @(posedge clock);
        @(negedge clock);
        reset = 0;
    endtask
    
    // Task to set input values
    task set_inputs(
        input logic link, regdst, alusrcimm,
        input logic [4:0] aluop,
        input logic movn, movz, llsc, memread, memwrite,
        input logic membyte, memhalf, memsignextend,
        input logic left, right, regwrite, memtoreg, reverseendian,
        input logic [4:0] rs, rt,
        input logic wantrs, needrs, wantrt, needrt,
        input logic kernelmode,
        input logic [31:0] restartpc,
        input logic isbds, trap, trapcond, excanerr, mcanerr,
        input logic [31:0] readdata1, readdata2,
        input logic [16:0] signextimm
    );
        ID_Link = link;
        ID_RegDst = regdst;
        ID_ALUSrcImm = alusrcimm;
        ID_ALUOp = aluop;
        ID_Movn = movn;
        ID_Movz = movz;
        ID_LLSC = llsc;
        ID_MemRead = memread;
        ID_MemWrite = memwrite;
        ID_MemByte = membyte;
        ID_MemHalf = memhalf;
        ID_MemSignExtend = memsignextend;
        ID_Left = left;
        ID_Right = right;
        ID_RegWrite = regwrite;
        ID_MemtoReg = memtoreg;
        ID_ReverseEndian = reverseendian;
        ID_Rs = rs;
        ID_Rt = rt;
        ID_WantRsByEX = wantrs;
        ID_NeedRsByEX = needrs;
        ID_WantRtByEX = wantrt;
        ID_NeedRtByEX = needrt;
        ID_KernelMode = kernelmode;
        ID_RestartPC = restartpc;
        ID_IsBDS = isbds;
        ID_Trap = trap;
        ID_TrapCond = trapcond;
        ID_EX_CanErr = excanerr;
        ID_M_CanErr = mcanerr;
        ID_ReadData1 = readdata1;
        ID_ReadData2 = readdata2;
        ID_SignExtImm = signextimm;
    endtask
    
    // Task to capture expected values
    task capture_expected();
        exp_EX_Link = EX_Link;
        exp_EX_ALUSrcImm = EX_ALUSrcImm;
        exp_EX_ALUOp = EX_ALUOp;
        exp_EX_Movn = EX_Movn;
        exp_EX_Movz = EX_Movz;
        exp_EX_LLSC = EX_LLSC;
        exp_EX_MemRead = EX_MemRead;
        exp_EX_MemWrite = EX_MemWrite;
        exp_EX_MemByte = EX_MemByte;
        exp_EX_MemHalf = EX_MemHalf;
        exp_EX_MemSignExtend = EX_MemSignExtend;
        exp_EX_Left = EX_Left;
        exp_EX_Right = EX_Right;
        exp_EX_RegWrite = EX_RegWrite;
        exp_EX_MemtoReg = EX_MemtoReg;
        exp_EX_ReverseEndian = EX_ReverseEndian;
        exp_EX_Rs = EX_Rs;
        exp_EX_Rt = EX_Rt;
        exp_EX_WantRsByEX = EX_WantRsByEX;
        exp_EX_NeedRsByEX = EX_NeedRsByEX;
        exp_EX_WantRtByEX = EX_WantRtByEX;
        exp_EX_NeedRtByEX = EX_NeedRtByEX;
        exp_EX_KernelMode = EX_KernelMode;
        exp_EX_RestartPC = EX_RestartPC;
        exp_EX_IsBDS = EX_IsBDS;
        exp_EX_Trap = EX_Trap;
        exp_EX_TrapCond = EX_TrapCond;
        exp_EX_EX_CanErr = EX_EX_CanErr;
        exp_EX_M_CanErr = EX_M_CanErr;
        exp_EX_ReadData1 = EX_ReadData1;
        exp_EX_ReadData2 = EX_ReadData2;
        exp_EX_SignExtImm = EX_SignExtImm;
        exp_EX_Rd = EX_Rd;
        exp_EX_Shamt = EX_Shamt;
    endtask
    
    // Task to check outputs
    task check_outputs();
        if (EX_Link !== exp_EX_Link) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Link mismatch");
        if (EX_ALUSrcImm !== exp_EX_ALUSrcImm) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ALUSrcImm mismatch");
        if (EX_ALUOp !== exp_EX_ALUOp) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ALUOp mismatch");
        if (EX_Movn !== exp_EX_Movn) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Movn mismatch");
        if (EX_Movz !== exp_EX_Movz) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Movz mismatch");
        if (EX_LLSC !== exp_EX_LLSC) $fatal(1, "FAIL: [REQ_EX_STALL] EX_LLSC mismatch");
        if (EX_MemRead !== exp_EX_MemRead) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemRead mismatch");
        if (EX_MemWrite !== exp_EX_MemWrite) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemWrite mismatch");
        if (EX_MemByte !== exp_EX_MemByte) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemByte mismatch");
        if (EX_MemHalf !== exp_EX_MemHalf) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemHalf mismatch");
        if (EX_MemSignExtend !== exp_EX_MemSignExtend) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemSignExtend mismatch");
        if (EX_Left !== exp_EX_Left) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Left mismatch");
        if (EX_Right !== exp_EX_Right) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Right mismatch");
        if (EX_RegWrite !== exp_EX_RegWrite) $fatal(1, "FAIL: [REQ_EX_STALL] EX_RegWrite mismatch");
        if (EX_MemtoReg !== exp_EX_MemtoReg) $fatal(1, "FAIL: [REQ_EX_STALL] EX_MemtoReg mismatch");
        if (EX_ReverseEndian !== exp_EX_ReverseEndian) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReverseEndian mismatch");
        if (EX_Rs !== exp_EX_Rs) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rs mismatch");
        if (EX_Rt !== exp_EX_Rt) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rt mismatch");
        if (EX_WantRsByEX !== exp_EX_WantRsByEX) $fatal(1, "FAIL: [REQ_EX_STALL] EX_WantRsByEX mismatch");
        if (EX_NeedRsByEX !== exp_EX_NeedRsByEX) $fatal(1, "FAIL: [REQ_EX_STALL] EX_NeedRsByEX mismatch");
        if (EX_WantRtByEX !== exp_EX_WantRtByEX) $fatal(1, "FAIL: [REQ_EX_STALL] EX_WantRtByEX mismatch");
        if (EX_NeedRtByEX !== exp_EX_NeedRtByEX) $fatal(1, "FAIL: [REQ_EX_STALL] EX_NeedRtByEX mismatch");
        if (EX_KernelMode !== exp_EX_KernelMode) $fatal(1, "FAIL: [REQ_EX_STALL] EX_KernelMode mismatch");
        if (EX_RestartPC !== exp_EX_RestartPC) $fatal(1, "FAIL: [REQ_EX_STALL] EX_RestartPC mismatch");
        if (EX_IsBDS !== exp_EX_IsBDS) $fatal(1, "FAIL: [REQ_EX_STALL] EX_IsBDS mismatch");
        if (EX_Trap !== exp_EX_Trap) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Trap mismatch");
        if (EX_TrapCond !== exp_EX_TrapCond) $fatal(1, "FAIL: [REQ_EX_STALL] EX_TrapCond mismatch");
        if (EX_EX_CanErr !== exp_EX_EX_CanErr) $fatal(1, "FAIL: [REQ_EX_STALL] EX_EX_CanErr mismatch");
        if (EX_M_CanErr !== exp_EX_M_CanErr) $fatal(1, "FAIL: [REQ_EX_STALL] EX_M_CanErr mismatch");
        if (EX_ReadData1 !== exp_EX_ReadData1) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReadData1 mismatch");
        if (EX_ReadData2 !== exp_EX_ReadData2) $fatal(1, "FAIL: [REQ_EX_STALL] EX_ReadData2 mismatch");
        if (EX_SignExtImm !== exp_EX_SignExtImm) $fatal(1, "FAIL: [REQ_EX_STALL] EX_SignExtImm mismatch");
        if (EX_Rd !== exp_EX_Rd) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Rd mismatch");
        if (EX_Shamt !== exp_EX_Shamt) $fatal(1, "FAIL: [REQ_EX_STALL] EX_Shamt mismatch");
    endtask
    
    // Test 1: ex_stall_active
    task test_ex_stall_active();
        // Load initial values
        set_inputs(1, 1, 1, 5'b10101, 1, 0, 1, 1, 0, 1, 0, 1, 1, 0, 1, 1, 0,
                   5'b01010, 5'b10100, 1, 0, 1, 0, 1, 32'h12345678, 1, 1, 0, 1, 0,
                   32'hAAAAAAAA, 32'hBBBBBBBB, 17'h1ABCD);
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        @(negedge clock);
        
        // Capture expected values
        capture_expected();
        
        // Change inputs while EX_Stall is asserted
        set_inputs(0, 0, 0, 5'b00000, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0, 1,
                   5'b00000, 5'b00000, 0, 1, 0, 1, 0, 32'hDEADBEEF, 0, 0, 1, 0, 1,
                   32'h11111111, 32'h22222222, 17'h0FFFF);
        EX_Stall = 1;
        @(posedge clock);
        @(negedge clock);
        
        // Check outputs unchanged
        check_outputs();
    endtask
    
    // Test 2: ex_stall_with_id_stall
    task test_ex_stall_with_id_stall();
        // Load initial values
        set_inputs(0, 1, 0, 5'b11011, 0, 1, 1, 0, 1, 0, 1, 0, 1, 1, 0, 1, 1,
                   5'b11111, 5'b00001, 1, 1, 0, 0, 1, 32'h89ABCDEF, 1, 0, 1, 0, 1,
                   32'h33333333, 32'h44444444, 17'h1FFFF);
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        @(negedge clock);
        
        // Capture expected values
        capture_expected();
        
        // Change inputs with both stalls asserted
        set_inputs(1, 0, 1, 5'b00100, 1, 0, 0, 1, 0, 1, 0, 1, 0, 0, 1, 0, 0,
                   5'b00000, 5'b11111, 0, 0, 1, 1, 0, 32'hFFFFFFFF, 0, 1, 0, 1, 0,
                   32'h55555555, 32'h66666666, 17'h10000);
        ID_Stall = 1;
        EX_Stall = 1;
        @(posedge clock);
        @(negedge clock);
        
        // Check outputs unchanged
        check_outputs();
    endtask
    
    // Test 3: ex_stall_with_flush
    task test_ex_stall_with_flush();
        // Load initial values
        set_inputs(1, 0, 1, 5'b01110, 1, 1, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 0,
                   5'b00101, 5'b11010, 0, 1, 1, 0, 1, 32'h13579BDF, 0, 1, 1, 1, 1,
                   32'h77777777, 32'h88888888, 17'h0AAAA);
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        @(negedge clock);
        
        // Capture expected values
        capture_expected();
        
        // Change inputs with flush and EX_Stall asserted
        set_inputs(0, 1, 0, 5'b00000, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 1,
                   5'b00000, 5'b00000, 1, 0, 0, 1, 0, 32'h00000000, 1, 0, 0, 0, 0,
                   32'h99999999, 32'hAAAAAAAA, 17'h15555);
        ID_Flush = 1;
        EX_Stall = 1;
        @(posedge clock);
        @(negedge clock);
        
        // Check outputs unchanged (EX_Stall overrides flush)
        check_outputs();
    endtask
    
    // Test 4: stall_with_changed_operand
    task test_stall_with_changed_operand();
        // Load initial values
        set_inputs(0, 0, 0, 5'b10001, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                   5'b01010, 5'b10101, 0, 0, 0, 0, 0, 32'h0F0F0F0F, 0, 0, 0, 0, 0,
                   32'h12345678, 32'h87654321, 17'h0FFFF);
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Flush = 0;
        @(posedge clock);
        @(negedge clock);
        
        // Capture expected values
        capture_expected();
        
        // Change only operand data while EX_Stall is asserted
        set_inputs(0, 0, 0, 5'b10001, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                   5'b01010, 5'b10101, 0, 0, 0, 0, 0, 32'h0F0F0F0F, 0, 0, 0, 0, 0,
                   32'hDEADBEEF, 32'hCAFEBABE, 17'h0FFFF);
        EX_Stall = 1;
        @(posedge clock);
        @(negedge clock);
        
        // Check outputs unchanged
        check_outputs();
    endtask
    
    // Main test sequence
    initial begin
        apply_reset();
        
        // Run all tests
        test_ex_stall_active();
        test_ex_stall_with_id_stall();
        test_ex_stall_with_flush();
        test_stall_with_changed_operand();
        
        $display("PASS: [REQ_EX_STALL]");
        $finish;
    end
    
endmodule

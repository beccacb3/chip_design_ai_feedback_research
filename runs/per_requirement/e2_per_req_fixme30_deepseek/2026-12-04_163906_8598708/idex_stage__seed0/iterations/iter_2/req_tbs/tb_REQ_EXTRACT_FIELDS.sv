module tb_REQ_EXTRACT_FIELDS;
    // DUT signals
    logic clock;
    logic reset;
    logic ID_Flush, ID_Stall, EX_Stall;
    logic ID_Link, ID_RegDst, ID_ALUSrcImm;
    logic [4:0] ID_ALUOp;
    logic ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
    logic ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right;
    logic ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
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
    logic EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right;
    logic EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    logic [4:0] EX_Rs, EX_Rt;
    logic EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    logic EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
    logic [31:0] EX_ReadData1, EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0] EX_Rd, EX_Shamt;
    
    // DUT instantiation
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
    initial clock = 0;
    always #5 clock = ~clock;
    
    // Task to apply stimulus and check
    task automatic check_extract(input [16:0] imm, input string test_name);
        logic [31:0] expected_signext;
        logic [4:0] expected_rd, expected_shamt;
        begin
            // Reset and setup
            reset = 1;
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            @(posedge clock);
            #1;
            reset = 0;
            
            // Apply input
            ID_SignExtImm = imm;
            @(posedge clock);
            #1; // Sample after edge
            
            // Compute expected values
            expected_signext = {{15{imm[16]}}, imm};
            expected_rd = expected_signext[15:11];
            expected_shamt = expected_signext[10:6];
            
            // Check EX_SignExtImm
            if (EX_SignExtImm !== expected_signext) begin
                $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_SignExtImm mismatch. Expected %h, got %h", 
                       test_name, expected_signext, EX_SignExtImm);
            end
            
            // Check EX_Rd
            if (EX_Rd !== expected_rd) begin
                $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_Rd mismatch. Expected %h, got %h", 
                       test_name, expected_rd, EX_Rd);
            end
            
            // Check EX_Shamt
            if (EX_Shamt !== expected_shamt) begin
                $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] %s: EX_Shamt mismatch. Expected %h, got %h", 
                       test_name, expected_shamt, EX_Shamt);
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize all inputs
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 5'b0;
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
        ID_Rs = 5'b0;
        ID_Rt = 5'b0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 32'b0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 32'b0;
        ID_ReadData2 = 32'b0;
        ID_SignExtImm = 17'b0;
        
        // Wait for reset to take effect
        @(posedge clock);
        #1;
        reset = 0;
        
        // Test 1: rd_field_nonzero - rd=5'b10101, shamt=5'b00000
        check_extract(17'b0_10101_00000_00000, "rd_field_nonzero");
        
        // Test 2: shamt_field_nonzero - rd=5'b00000, shamt=5'b11011
        check_extract(17'b0_00000_11011_00000, "shamt_field_nonzero");
        
        // Test 3: both_fields_zero - rd=5'b00000, shamt=5'b00000
        check_extract(17'b0_00000_00000_00000, "both_fields_zero");
        
        // Test 4: both fields nonzero (additional coverage)
        check_extract(17'b0_10101_11011_00000, "both_fields_nonzero");
        
        // Test 5: sign extension with nonzero fields
        check_extract(17'b1_10101_11011_00000, "sign_ext_with_fields");
        
        $display("PASS: [REQ_EXTRACT_FIELDS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] Testbench timeout");
    end
    
endmodule

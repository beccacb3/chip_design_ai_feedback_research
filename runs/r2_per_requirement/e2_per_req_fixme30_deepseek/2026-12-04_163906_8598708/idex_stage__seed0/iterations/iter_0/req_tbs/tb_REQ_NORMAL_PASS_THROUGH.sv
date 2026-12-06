`timescale 1ns/1ps

module tb_REQ_NORMAL_PASS_THROUGH;
    // DUT interface signals
    reg clock = 0;
    reg reset = 0;
    reg ID_Flush = 0;
    reg ID_Stall = 0;
    reg EX_Stall = 0;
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
    
    // DUT outputs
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
    always #5 clock = ~clock;
    
    // Task to apply stimulus and check outputs
    task check_pass_through;
        input [31:0] test_id;
        input ID_Link_in;
        input ID_RegDst_in;
        input ID_ALUSrcImm_in;
        input [4:0] ID_ALUOp_in;
        input ID_Movn_in;
        input ID_Movz_in;
        input ID_LLSC_in;
        input ID_MemRead_in;
        input ID_MemWrite_in;
        input ID_MemByte_in;
        input ID_MemHalf_in;
        input ID_MemSignExtend_in;
        input ID_Left_in;
        input ID_Right_in;
        input ID_RegWrite_in;
        input ID_MemtoReg_in;
        input ID_ReverseEndian_in;
        input [4:0] ID_Rs_in;
        input [4:0] ID_Rt_in;
        input ID_WantRsByEX_in;
        input ID_NeedRsByEX_in;
        input ID_WantRtByEX_in;
        input ID_NeedRtByEX_in;
        input ID_KernelMode_in;
        input [31:0] ID_RestartPC_in;
        input ID_IsBDS_in;
        input ID_Trap_in;
        input ID_TrapCond_in;
        input ID_EX_CanErr_in;
        input ID_M_CanErr_in;
        input [31:0] ID_ReadData1_in;
        input [31:0] ID_ReadData2_in;
        input [16:0] ID_SignExtImm_in;
        
        // Expected values
        reg [31:0] expected_signext;
        reg [1:0] expected_linkregdst;
        reg [4:0] expected_rd;
        reg [4:0] expected_shamt;
        
        begin
            // Apply stimulus
            ID_Link = ID_Link_in;
            ID_RegDst = ID_RegDst_in;
            ID_ALUSrcImm = ID_ALUSrcImm_in;
            ID_ALUOp = ID_ALUOp_in;
            ID_Movn = ID_Movn_in;
            ID_Movz = ID_Movz_in;
            ID_LLSC = ID_LLSC_in;
            ID_MemRead = ID_MemRead_in;
            ID_MemWrite = ID_MemWrite_in;
            ID_MemByte = ID_MemByte_in;
            ID_MemHalf = ID_MemHalf_in;
            ID_MemSignExtend = ID_MemSignExtend_in;
            ID_Left = ID_Left_in;
            ID_Right = ID_Right_in;
            ID_RegWrite = ID_RegWrite_in;
            ID_MemtoReg = ID_MemtoReg_in;
            ID_ReverseEndian = ID_ReverseEndian_in;
            ID_Rs = ID_Rs_in;
            ID_Rt = ID_Rt_in;
            ID_WantRsByEX = ID_WantRsByEX_in;
            ID_NeedRsByEX = ID_NeedRsByEX_in;
            ID_WantRtByEX = ID_WantRtByEX_in;
            ID_NeedRtByEX = ID_NeedRtByEX_in;
            ID_KernelMode = ID_KernelMode_in;
            ID_RestartPC = ID_RestartPC_in;
            ID_IsBDS = ID_IsBDS_in;
            ID_Trap = ID_Trap_in;
            ID_TrapCond = ID_TrapCond_in;
            ID_EX_CanErr = ID_EX_CanErr_in;
            ID_M_CanErr = ID_M_CanErr_in;
            ID_ReadData1 = ID_ReadData1_in;
            ID_ReadData2 = ID_ReadData2_in;
            ID_SignExtImm = ID_SignExtImm_in;
            
            // Wait for rising edge
            @(posedge clock);
            #1; // Sample after edge
            
            // Compute expected values
            expected_signext = {{15{ID_SignExtImm_in[16]}}, ID_SignExtImm_in};
            if (ID_Link_in)
                expected_linkregdst = 2'b10;
            else if (ID_RegDst_in)
                expected_linkregdst = 2'b01;
            else
                expected_linkregdst = 2'b00;
            expected_rd = expected_signext[25:21];
            expected_shamt = expected_signext[10:6];
            
            // Check all outputs
            if (EX_Link !== ID_Link_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Link mismatch. Expected %0b, got %0b", test_id, ID_Link_in, EX_Link);
            if (EX_LinkRegDst !== expected_linkregdst) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_LinkRegDst mismatch. Expected %0b, got %0b", test_id, expected_linkregdst, EX_LinkRegDst);
            if (EX_ALUSrcImm !== ID_ALUSrcImm_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ALUSrcImm mismatch", test_id);
            if (EX_ALUOp !== ID_ALUOp_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ALUOp mismatch", test_id);
            if (EX_Movn !== ID_Movn_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Movn mismatch", test_id);
            if (EX_Movz !== ID_Movz_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Movz mismatch", test_id);
            if (EX_LLSC !== ID_LLSC_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_LLSC mismatch", test_id);
            if (EX_MemRead !== ID_MemRead_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemRead mismatch", test_id);
            if (EX_MemWrite !== ID_MemWrite_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemWrite mismatch", test_id);
            if (EX_MemByte !== ID_MemByte_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemByte mismatch", test_id);
            if (EX_MemHalf !== ID_MemHalf_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemHalf mismatch", test_id);
            if (EX_MemSignExtend !== ID_MemSignExtend_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemSignExtend mismatch", test_id);
            if (EX_Left !== ID_Left_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Left mismatch", test_id);
            if (EX_Right !== ID_Right_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Right mismatch", test_id);
            if (EX_RegWrite !== ID_RegWrite_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_RegWrite mismatch", test_id);
            if (EX_MemtoReg !== ID_MemtoReg_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemtoReg mismatch", test_id);
            if (EX_ReverseEndian !== ID_ReverseEndian_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReverseEndian mismatch", test_id);
            if (EX_Rs !== ID_Rs_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rs mismatch", test_id);
            if (EX_Rt !== ID_Rt_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rt mismatch", test_id);
            if (EX_WantRsByEX !== ID_WantRsByEX_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_WantRsByEX mismatch", test_id);
            if (EX_NeedRsByEX !== ID_NeedRsByEX_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_NeedRsByEX mismatch", test_id);
            if (EX_WantRtByEX !== ID_WantRtByEX_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_WantRtByEX mismatch", test_id);
            if (EX_NeedRtByEX !== ID_NeedRtByEX_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_NeedRtByEX mismatch", test_id);
            if (EX_KernelMode !== ID_KernelMode_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_KernelMode mismatch", test_id);
            if (EX_RestartPC !== ID_RestartPC_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_RestartPC mismatch", test_id);
            if (EX_IsBDS !== ID_IsBDS_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_IsBDS mismatch", test_id);
            if (EX_Trap !== ID_Trap_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Trap mismatch", test_id);
            if (EX_TrapCond !== ID_TrapCond_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_TrapCond mismatch", test_id);
            if (EX_EX_CanErr !== ID_EX_CanErr_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_EX_CanErr mismatch", test_id);
            if (EX_M_CanErr !== ID_M_CanErr_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_M_CanErr mismatch", test_id);
            if (EX_ReadData1 !== ID_ReadData1_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReadData1 mismatch", test_id);
            if (EX_ReadData2 !== ID_ReadData2_in) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReadData2 mismatch", test_id);
            if (EX_SignExtImm !== expected_signext) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_SignExtImm mismatch. Expected %h, got %h", test_id, expected_signext, EX_SignExtImm);
            if (EX_Rd !== expected_rd) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rd mismatch. Expected %0d, got %0d", test_id, expected_rd, EX_Rd);
            if (EX_Shamt !== expected_shamt) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Shamt mismatch. Expected %0d, got %0d", test_id, expected_shamt, EX_Shamt);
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
        
        // Apply reset
        @(posedge clock);
        #1;
        reset = 0;
        
        // Test 1: normal_operation - all zeros
        check_pass_through(1, 0, 0, 0, 5'b0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 5'b0, 5'b0, 0, 0, 0, 0, 0, 32'b0, 0, 0, 0, 0, 0, 32'b0, 32'b0, 17'b0);
        
        // Test 2: normal_with_data - random data values
        check_pass_through(2, 1, 1, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5'b01010, 5'b10100, 1, 1, 1, 1, 1, 32'hDEADBEEF, 1, 1, 1, 1, 1, 32'h12345678, 32'h9ABCDEF0, 17'b10101010101010101);
        
        // Test 3: normal_with_control - specific control signals
        check_pass_through(3, 0, 1, 0, 5'b01110, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 5'b11111, 5'b00000, 0, 1, 0, 1, 0, 32'hCAFEBABE, 0, 1, 0, 1, 0, 32'h0F0F0F0F, 32'hF0F0F0F0, 17'b00000000000000001);
        
        // Test 4: normal_operation - all ones
        check_pass_through(4, 1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5'b11111, 5'b11111, 1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1, 32'hFFFFFFFF, 32'hFFFFFFFF, 17'b11111111111111111);
        
        // Test 5: normal_with_data - alternating pattern
        check_pass_through(5, 0, 0, 1, 5'b01010, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 5'b10101, 5'b01010, 1, 0, 1, 0, 1, 32'hAAAAAAAA, 0, 1, 0, 1, 0, 32'h55555555, 32'hAAAAAAAA, 17'b01010101010101010);
        
        $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
        $finish;
    end
    
endmodule

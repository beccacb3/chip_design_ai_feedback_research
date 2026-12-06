`timescale 1ns/1ps

module tb_REQ_NORMAL_PASS_THROUGH;
    // DUT signals
    reg clock = 0;
    reg reset = 0;
    reg ID_Flush = 0;
    reg ID_Stall = 0;
    reg EX_Stall = 0;
    
    // Control inputs
    reg ID_Link, ID_RegDst, ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
    reg ID_MemByte, ID_MemHalf, ID_MemSignExtend;
    reg ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
    reg [4:0] ID_Rs, ID_Rt;
    reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
    reg [31:0] ID_ReadData1, ID_ReadData2;
    reg [16:0] ID_SignExtImm;
    
    // DUT outputs
    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
    wire EX_MemByte, EX_MemHalf, EX_MemSignExtend;
    wire EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    wire [4:0] EX_Rs, EX_Rt;
    wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
    wire [31:0] EX_ReadData1, EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd, EX_Shamt;
    
    // Expected values
    reg [31:0] expected_SignExtImm;
    reg [4:0] expected_Rd, expected_Shamt;
    reg [1:0] expected_LinkRegDst;
    reg [31:0] temp_signext;
    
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
        begin
            // Apply stimulus at negedge
            @(negedge clock);
            // Set all inputs
            ID_Link = $urandom & 1;
            ID_RegDst = $urandom & 1;
            ID_ALUSrcImm = $urandom & 1;
            ID_ALUOp = $urandom;
            ID_Movn = $urandom & 1;
            ID_Movz = $urandom & 1;
            ID_LLSC = $urandom & 1;
            ID_MemRead = $urandom & 1;
            ID_MemWrite = $urandom & 1;
            ID_MemByte = $urandom & 1;
            ID_MemHalf = $urandom & 1;
            ID_MemSignExtend = $urandom & 1;
            ID_Left = $urandom & 1;
            ID_Right = $urandom & 1;
            ID_RegWrite = $urandom & 1;
            ID_MemtoReg = $urandom & 1;
            ID_ReverseEndian = $urandom & 1;
            ID_Rs = $urandom;
            ID_Rt = $urandom;
            ID_WantRsByEX = $urandom & 1;
            ID_NeedRsByEX = $urandom & 1;
            ID_WantRtByEX = $urandom & 1;
            ID_NeedRtByEX = $urandom & 1;
            ID_KernelMode = $urandom & 1;
            ID_RestartPC = $urandom;
            ID_IsBDS = $urandom & 1;
            ID_Trap = $urandom & 1;
            ID_TrapCond = $urandom & 1;
            ID_EX_CanErr = $urandom & 1;
            ID_M_CanErr = $urandom & 1;
            ID_ReadData1 = $urandom;
            ID_ReadData2 = $urandom;
            ID_SignExtImm = $urandom;
            
            // Compute expected values using proper sign extension
            if (ID_SignExtImm[16])
                temp_signext = {15'h7FFF, ID_SignExtImm};
            else
                temp_signext = {15'h0000, ID_SignExtImm};
            expected_SignExtImm = temp_signext;
            
            // Extract Rd and Shamt from the original 17-bit immediate
            // The DUT extracts these from the sign-extended value's bit positions
            // that correspond to the original immediate's bit positions
            expected_Rd = ID_SignExtImm[16:12];  // bits 16:12 of original 17-bit
            expected_Shamt = ID_SignExtImm[10:6]; // bits 10:6 of original 17-bit
            
            if (ID_Link)
                expected_LinkRegDst = 2'b10;
            else if (ID_RegDst)
                expected_LinkRegDst = 2'b01;
            else
                expected_LinkRegDst = 2'b00;
            
            // Wait for rising edge and settle
            @(posedge clock);
            #1;
            
            // Check all outputs
            if (EX_Link !== ID_Link)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Link mismatch. Expected %0b, got %0b", test_id, ID_Link, EX_Link);
            if (EX_LinkRegDst !== expected_LinkRegDst)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_LinkRegDst mismatch. Expected %0b, got %0b", test_id, expected_LinkRegDst, EX_LinkRegDst);
            if (EX_ALUSrcImm !== ID_ALUSrcImm)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ALUSrcImm mismatch", test_id);
            if (EX_ALUOp !== ID_ALUOp)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ALUOp mismatch", test_id);
            if (EX_Movn !== ID_Movn)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Movn mismatch", test_id);
            if (EX_Movz !== ID_Movz)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Movz mismatch", test_id);
            if (EX_LLSC !== ID_LLSC)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_LLSC mismatch", test_id);
            if (EX_MemRead !== ID_MemRead)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemRead mismatch", test_id);
            if (EX_MemWrite !== ID_MemWrite)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemWrite mismatch", test_id);
            if (EX_MemByte !== ID_MemByte)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemByte mismatch", test_id);
            if (EX_MemHalf !== ID_MemHalf)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemHalf mismatch", test_id);
            if (EX_MemSignExtend !== ID_MemSignExtend)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemSignExtend mismatch", test_id);
            if (EX_Left !== ID_Left)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Left mismatch", test_id);
            if (EX_Right !== ID_Right)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Right mismatch", test_id);
            if (EX_RegWrite !== ID_RegWrite)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_RegWrite mismatch", test_id);
            if (EX_MemtoReg !== ID_MemtoReg)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemtoReg mismatch", test_id);
            if (EX_ReverseEndian !== ID_ReverseEndian)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReverseEndian mismatch", test_id);
            if (EX_Rs !== ID_Rs)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rs mismatch", test_id);
            if (EX_Rt !== ID_Rt)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rt mismatch", test_id);
            if (EX_WantRsByEX !== ID_WantRsByEX)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_WantRsByEX mismatch", test_id);
            if (EX_NeedRsByEX !== ID_NeedRsByEX)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_NeedRsByEX mismatch", test_id);
            if (EX_WantRtByEX !== ID_WantRtByEX)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_WantRtByEX mismatch", test_id);
            if (EX_NeedRtByEX !== ID_NeedRtByEX)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_NeedRtByEX mismatch", test_id);
            if (EX_KernelMode !== ID_KernelMode)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_KernelMode mismatch", test_id);
            if (EX_RestartPC !== ID_RestartPC)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_RestartPC mismatch", test_id);
            if (EX_IsBDS !== ID_IsBDS)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_IsBDS mismatch", test_id);
            if (EX_Trap !== ID_Trap)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Trap mismatch", test_id);
            if (EX_TrapCond !== ID_TrapCond)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_TrapCond mismatch", test_id);
            if (EX_EX_CanErr !== ID_EX_CanErr)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_EX_CanErr mismatch", test_id);
            if (EX_M_CanErr !== ID_M_CanErr)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_M_CanErr mismatch", test_id);
            if (EX_ReadData1 !== ID_ReadData1)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReadData1 mismatch", test_id);
            if (EX_ReadData2 !== ID_ReadData2)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReadData2 mismatch", test_id);
            if (EX_SignExtImm !== expected_SignExtImm)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_SignExtImm mismatch. Expected %0h, got %0h", test_id, expected_SignExtImm, EX_SignExtImm);
            if (EX_Rd !== expected_Rd)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rd mismatch. Expected %0h, got %0h", test_id, expected_Rd, EX_Rd);
            if (EX_Shamt !== expected_Shamt)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Shamt mismatch. Expected %0h, got %0h", test_id, expected_Shamt, EX_Shamt);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Reset DUT
        reset = 1;
        @(negedge clock);
        @(posedge clock);
        #1;
        reset = 0;
        @(negedge clock);
        
        // Scenario 1: normal_operation - basic pass through with random values
        check_pass_through(1);
        
        // Scenario 2: normal_with_data - specific data values
        @(negedge clock);
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hCAFEBABE;
        ID_RestartPC = 32'h12345678;
        ID_SignExtImm = 17'h1FFFF; // negative value
        ID_Rs = 5'b10101;
        ID_Rt = 5'b01010;
        @(posedge clock);
        #1;
        if (EX_ReadData1 !== 32'hDEADBEEF)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 2: EX_ReadData1 mismatch");
        if (EX_ReadData2 !== 32'hCAFEBABE)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 2: EX_ReadData2 mismatch");
        if (EX_RestartPC !== 32'h12345678)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 2: EX_RestartPC mismatch");
        if (EX_SignExtImm !== 32'hFFFFFFFF)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 2: EX_SignExtImm mismatch");
        if (EX_Rs !== 5'b10101)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 2: EX_Rs mismatch");
        if (EX_Rt !== 5'b01010)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 2: EX_Rt mismatch");
        // Check Rd and Shamt for this specific value
        if (EX_Rd !== 5'b11111) // bits 16:12 of 17'h1FFFF
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 2: EX_Rd mismatch. Expected 1f, got %0h", EX_Rd);
        if (EX_Shamt !== 5'b11111) // bits 10:6 of 17'h1FFFF
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 2: EX_Shamt mismatch. Expected 1f, got %0h", EX_Shamt);
        
        // Scenario 3: normal_with_control - specific control signals
        @(negedge clock);
        ID_Link = 1;
        ID_RegDst = 0;
        ID_ALUOp = 5'b10101;
        ID_ALUSrcImm = 1;
        ID_MemRead = 1;
        ID_MemWrite = 0;
        ID_RegWrite = 1;
        ID_MemtoReg = 1;
        ID_SignExtImm = 17'h0FFFF; // positive value
        @(posedge clock);
        #1;
        if (EX_Link !== 1)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_Link mismatch");
        if (EX_LinkRegDst !== 2'b10)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_LinkRegDst mismatch");
        if (EX_ALUOp !== 5'b10101)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_ALUOp mismatch");
        if (EX_ALUSrcImm !== 1)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_ALUSrcImm mismatch");
        if (EX_MemRead !== 1)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_MemRead mismatch");
        if (EX_MemWrite !== 0)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_MemWrite mismatch");
        if (EX_RegWrite !== 1)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_RegWrite mismatch");
        if (EX_MemtoReg !== 1)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_MemtoReg mismatch");
        if (EX_SignExtImm !== 32'h0000FFFF)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_SignExtImm mismatch");
        // Check Rd and Shamt for this specific value
        if (EX_Rd !== 5'b01111) // bits 16:12 of 17'h0FFFF
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_Rd mismatch. Expected 0f, got %0h", EX_Rd);
        if (EX_Shamt !== 5'b11111) // bits 10:6 of 17'h0FFFF
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test 3: EX_Shamt mismatch. Expected 1f, got %0h", EX_Shamt);
        
        // Additional random tests
        repeat (10) begin
            check_pass_through(4);
        end
        
        $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
        $finish;
    end
    
endmodule

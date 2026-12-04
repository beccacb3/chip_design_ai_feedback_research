`timescale 1ns/1ps

module tb_REQ_EXTRACT_FIELDS;
    // DUT signals
    reg clock = 0;
    reg reset;
    reg ID_Flush, ID_Stall, EX_Stall;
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
    
    // Function to compute expected sign-extended value
    function [31:0] compute_expected_signext;
        input [16:0] imm;
        begin
            if (imm[16])
                compute_expected_signext = {15'h7FFF, imm};
            else
                compute_expected_signext = {15'h0000, imm};
        end
    endfunction
    
    // Task to apply stimulus and check
    task check_extract_fields;
        input [16:0] imm;
        input [4:0] expected_rd;
        input [4:0] expected_shamt;
        input string test_name;
        reg [31:0] expected_signext;
        begin
            // Compute expected sign-extended value
            expected_signext = compute_expected_signext(imm);
            
            // Apply stimulus
            @(negedge clock);
            reset = 0;
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            ID_SignExtImm = imm;
            // Set all other inputs to known values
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
            
            @(posedge clock);
            @(negedge clock);
            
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
        
        // Apply reset
        @(negedge clock);
        @(posedge clock);
        @(negedge clock);
        reset = 0;
        
        // Test 1: rd_field_nonzero
        // Set rd = 5'b10101 (bits [15:11] = 10101)
        // Set shamt = 5'b00000 (bits [10:6] = 00000)
        // Sign bit (bit 16) = 0, so sign extension = 0
        check_extract_fields(
            17'b0_10101_00000_0,  // imm: bit16=0, rd=10101, shamt=00000, bit0=0
            5'b10101,             // expected_rd
            5'b00000,             // expected_shamt
            "rd_field_nonzero"
        );
        
        // Test 2: shamt_field_nonzero
        // Set rd = 5'b00000 (bits [15:11] = 00000)
        // Set shamt = 5'b11011 (bits [10:6] = 11011)
        // Sign bit (bit 16) = 0, so sign extension = 0
        check_extract_fields(
            17'b0_00000_11011_0,  // imm: bit16=0, rd=00000, shamt=11011, bit0=0
            5'b00000,             // expected_rd
            5'b11011,             // expected_shamt
            "shamt_field_nonzero"
        );
        
        // Test 3: both_fields_zero
        // Set rd = 5'b00000 (bits [15:11] = 00000)
        // Set shamt = 5'b00000 (bits [10:6] = 00000)
        // Sign bit (bit 16) = 0, so sign extension = 0
        check_extract_fields(
            17'b0_00000_00000_0,  // imm: bit16=0, rd=00000, shamt=00000, bit0=0
            5'b00000,             // expected_rd
            5'b00000,             // expected_shamt
            "both_fields_zero"
        );
        
        // Additional test: negative immediate to verify sign extension
        // Set rd = 5'b11111 (bits [15:11] = 11111)
        // Set shamt = 5'b11111 (bits [10:6] = 11111)
        // Sign bit (bit 16) = 1, so sign extension = all ones
        check_extract_fields(
            17'b1_11111_11111_1,  // imm: bit16=1, rd=11111, shamt=11111, bit0=1
            5'b11111,             // expected_rd
            5'b11111,             // expected_shamt
            "negative_immediate"
        );
        
        $display("PASS: [REQ_EXTRACT_FIELDS]");
        $finish;
    end
    
endmodule

// Testbench for REQ_EXTRACT_FIELDS
// Verifies that EX_Rd and EX_Shamt are correctly extracted from EX_SignExtImm
// EX_Rd = EX_SignExtImm[15:11], EX_Shamt = EX_SignExtImm[10:6]

`timescale 1ns / 1ps

module tb_REQ_EXTRACT_FIELDS;

    // DUT signals
    reg         clock;
    reg         reset;
    reg         ID_Flush;
    reg         ID_Stall;
    reg         EX_Stall;
    reg         ID_Link;
    reg         ID_RegDst;
    reg         ID_ALUSrcImm;
    reg  [4:0]  ID_ALUOp;
    reg         ID_Movn;
    reg         ID_Movz;
    reg         ID_LLSC;
    reg         ID_MemRead;
    reg         ID_MemWrite;
    reg         ID_MemByte;
    reg         ID_MemHalf;
    reg         ID_MemSignExtend;
    reg         ID_Left;
    reg         ID_Right;
    reg         ID_RegWrite;
    reg         ID_MemtoReg;
    reg         ID_ReverseEndian;
    reg  [4:0]  ID_Rs;
    reg  [4:0]  ID_Rt;
    reg         ID_WantRsByEX;
    reg         ID_NeedRsByEX;
    reg         ID_WantRtByEX;
    reg         ID_NeedRtByEX;
    reg         ID_KernelMode;
    reg  [31:0] ID_RestartPC;
    reg         ID_IsBDS;
    reg         ID_Trap;
    reg         ID_TrapCond;
    reg         ID_EX_CanErr;
    reg         ID_M_CanErr;
    reg  [31:0] ID_ReadData1;
    reg  [31:0] ID_ReadData2;
    reg  [16:0] ID_SignExtImm;

    wire        EX_Link;
    wire [1:0]  EX_LinkRegDst;
    wire        EX_ALUSrcImm;
    wire [4:0]  EX_ALUOp;
    wire        EX_Movn;
    wire        EX_Movz;
    wire        EX_LLSC;
    wire        EX_MemRead;
    wire        EX_MemWrite;
    wire        EX_MemByte;
    wire        EX_MemHalf;
    wire        EX_MemSignExtend;
    wire        EX_Left;
    wire        EX_Right;
    wire        EX_RegWrite;
    wire        EX_MemtoReg;
    wire        EX_ReverseEndian;
    wire [4:0]  EX_Rs;
    wire [4:0]  EX_Rt;
    wire        EX_WantRsByEX;
    wire        EX_NeedRsByEX;
    wire        EX_WantRtByEX;
    wire        EX_NeedRtByEX;
    wire        EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire        EX_IsBDS;
    wire        EX_Trap;
    wire        EX_TrapCond;
    wire        EX_EX_CanErr;
    wire        EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0]  EX_Rd;
    wire [4:0]  EX_Shamt;

    // DUT instantiation
    IDEX_Stage dut (
        .clock          (clock),
        .reset          (reset),
        .ID_Flush       (ID_Flush),
        .ID_Stall       (ID_Stall),
        .EX_Stall       (EX_Stall),
        .ID_Link        (ID_Link),
        .ID_RegDst      (ID_RegDst),
        .ID_ALUSrcImm   (ID_ALUSrcImm),
        .ID_ALUOp       (ID_ALUOp),
        .ID_Movn        (ID_Movn),
        .ID_Movz        (ID_Movz),
        .ID_LLSC        (ID_LLSC),
        .ID_MemRead     (ID_MemRead),
        .ID_MemWrite    (ID_MemWrite),
        .ID_MemByte     (ID_MemByte),
        .ID_MemHalf     (ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left        (ID_Left),
        .ID_Right       (ID_Right),
        .ID_RegWrite    (ID_RegWrite),
        .ID_MemtoReg    (ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs          (ID_Rs),
        .ID_Rt          (ID_Rt),
        .ID_WantRsByEX  (ID_WantRsByEX),
        .ID_NeedRsByEX  (ID_NeedRsByEX),
        .ID_WantRtByEX  (ID_WantRtByEX),
        .ID_NeedRtByEX  (ID_NeedRtByEX),
        .ID_KernelMode  (ID_KernelMode),
        .ID_RestartPC   (ID_RestartPC),
        .ID_IsBDS       (ID_IsBDS),
        .ID_Trap        (ID_Trap),
        .ID_TrapCond    (ID_TrapCond),
        .ID_EX_CanErr   (ID_EX_CanErr),
        .ID_M_CanErr    (ID_M_CanErr),
        .ID_ReadData1   (ID_ReadData1),
        .ID_ReadData2   (ID_ReadData2),
        .ID_SignExtImm  (ID_SignExtImm),
        .EX_Link        (EX_Link),
        .EX_LinkRegDst  (EX_LinkRegDst),
        .EX_ALUSrcImm   (EX_ALUSrcImm),
        .EX_ALUOp       (EX_ALUOp),
        .EX_Movn        (EX_Movn),
        .EX_Movz        (EX_Movz),
        .EX_LLSC        (EX_LLSC),
        .EX_MemRead     (EX_MemRead),
        .EX_MemWrite    (EX_MemWrite),
        .EX_MemByte     (EX_MemByte),
        .EX_MemHalf     (EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left        (EX_Left),
        .EX_Right       (EX_Right),
        .EX_RegWrite    (EX_RegWrite),
        .EX_MemtoReg    (EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs          (EX_Rs),
        .EX_Rt          (EX_Rt),
        .EX_WantRsByEX  (EX_WantRsByEX),
        .EX_NeedRsByEX  (EX_NeedRsByEX),
        .EX_WantRtByEX  (EX_WantRtByEX),
        .EX_NeedRtByEX  (EX_NeedRtByEX),
        .EX_KernelMode  (EX_KernelMode),
        .EX_RestartPC   (EX_RestartPC),
        .EX_IsBDS       (EX_IsBDS),
        .EX_Trap        (EX_Trap),
        .EX_TrapCond    (EX_TrapCond),
        .EX_EX_CanErr   (EX_EX_CanErr),
        .EX_M_CanErr    (EX_M_CanErr),
        .EX_ReadData1   (EX_ReadData1),
        .EX_ReadData2   (EX_ReadData2),
        .EX_SignExtImm  (EX_SignExtImm),
        .EX_Rd          (EX_Rd),
        .EX_Shamt       (EX_Shamt)
    );

    // Clock generation
    always #5 clock = ~clock;

    // Task to initialize all inputs to default values
    task automatic init_inputs();
        ID_Flush        = 1'b0;
        ID_Stall        = 1'b0;
        EX_Stall        = 1'b0;
        ID_Link         = 1'b0;
        ID_RegDst       = 1'b0;
        ID_ALUSrcImm    = 1'b0;
        ID_ALUOp        = 5'b0;
        ID_Movn         = 1'b0;
        ID_Movz         = 1'b0;
        ID_LLSC         = 1'b0;
        ID_MemRead      = 1'b0;
        ID_MemWrite     = 1'b0;
        ID_MemByte      = 1'b0;
        ID_MemHalf      = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left         = 1'b0;
        ID_Right        = 1'b0;
        ID_RegWrite     = 1'b0;
        ID_MemtoReg     = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs           = 5'b0;
        ID_Rt           = 5'b0;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'b0;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'b0;
        ID_ReadData2    = 32'b0;
        ID_SignExtImm   = 17'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
    endtask

    // Task to drive a test vector and check results after one clock cycle
    task automatic drive_and_check(
        input [16:0] sign_ext_imm,
        input [4:0]  expected_rd,
        input [4:0]  expected_shamt,
        input [31:0] expected_sign_ext_imm_full
    );
        // Drive the input
        ID_SignExtImm = sign_ext_imm;
        
        // Wait for positive clock edge to latch
        @(posedge clock);
        
        // Allow a small delay for outputs to settle
        #1;
        
        // Check EX_Rd
        if (EX_Rd !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. Expected %b, got %b (ID_SignExtImm=%b)",
                   expected_rd, EX_Rd, sign_ext_imm);
        end
        
        // Check EX_Shamt
        if (EX_Shamt !== expected_shamt) begin
            $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt mismatch. Expected %b, got %b (ID_SignExtImm=%b)",
                   expected_shamt, EX_Shamt, sign_ext_imm);
        end
        
        // Check EX_SignExtImm full value
        if (EX_SignExtImm !== expected_sign_ext_imm_full) begin
            $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_SignExtImm mismatch. Expected %h, got %h (ID_SignExtImm=%b)",
                   expected_sign_ext_imm_full, EX_SignExtImm, sign_ext_imm);
        end
    endtask

    // Function to compute expected 32-bit sign-extended value from 17-bit input
    function automatic [31:0] sign_extend_17_to_32(input [16:0] val);
        sign_extend_17_to_32 = {{15{val[16]}}, val};
    endfunction

    // Main test sequence
    initial begin
        // Initialize clock and inputs
        clock = 1'b0;
        init_inputs();
        
        // Apply reset
        apply_reset();
        
        // After reset, drive some non-zero values to ensure DUT is active
        // and not in a flushed/stalled state that would zero outputs
        ID_RegWrite = 1'b1;  // Just to have some activity
        
        $display("=== Starting REQ_EXTRACT_FIELDS tests ===");
        
        // =============================================
        // Test 1: rd_field_nonzero
        // Set bits [15:11] to a non-zero pattern, shamt to zero
        // =============================================
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_full;
            
            // Pattern: rd = 5'b10101 (0x15), shamt = 5'b00000
            // ID_SignExtImm[15:11] = rd, ID_SignExtImm[10:6] = shamt
            // ID_SignExtImm is 17 bits: [16:0]
            // EX_SignExtImm[15:11] = rd, EX_SignExtImm[10:6] = shamt
            imm_val = 17'b0_10101_00000_00000;  // bit16=0, rd=10101, shamt=00000, lower=00000
            exp_rd = 5'b10101;
            exp_shamt = 5'b00000;
            exp_full = sign_extend_17_to_32(imm_val);
            
            $display("Test 1: rd_field_nonzero (rd=0x%h, shamt=0x%h)", exp_rd, exp_shamt);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_full);
        end
        
        // =============================================
        // Test 2: shamt_field_nonzero
        // Set bits [10:6] to a non-zero pattern, rd to zero
        // =============================================
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_full;
            
            // Pattern: rd = 5'b00000, shamt = 5'b11001 (0x19)
            imm_val = 17'b0_00000_11001_00000;
            exp_rd = 5'b00000;
            exp_shamt = 5'b11001;
            exp_full = sign_extend_17_to_32(imm_val);
            
            $display("Test 2: shamt_field_nonzero (rd=0x%h, shamt=0x%h)", exp_rd, exp_shamt);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_full);
        end
        
        // =============================================
        // Test 3: both_fields_zero
        // Set both rd and shamt to zero
        // =============================================
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_full;
            
            // Pattern: rd = 5'b00000, shamt = 5'b00000
            imm_val = 17'b0_00000_00000_00000;
            exp_rd = 5'b00000;
            exp_shamt = 5'b00000;
            exp_full = sign_extend_17_to_32(imm_val);
            
            $display("Test 3: both_fields_zero (rd=0x%h, shamt=0x%h)", exp_rd, exp_shamt);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_full);
        end
        
        // =============================================
        // Test 4: both_fields_nonzero
        // Additional corner: both fields have non-zero values
        // =============================================
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_full;
            
            // Pattern: rd = 5'b11111, shamt = 5'b11111
            imm_val = 17'b0_11111_11111_00000;
            exp_rd = 5'b11111;
            exp_shamt = 5'b11111;
            exp_full = sign_extend_17_to_32(imm_val);
            
            $display("Test 4: both_fields_nonzero (rd=0x%h, shamt=0x%h)", exp_rd, exp_shamt);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_full);
        end
        
        // =============================================
        // Test 5: Negative sign-extended value
        // Verify extraction works with sign bit set
        // =============================================
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_full;
            
            // Pattern: sign bit = 1, rd = 5'b01010, shamt = 5'b10101
            imm_val = 17'b1_01010_10101_00000;
            exp_rd = 5'b01010;
            exp_shamt = 5'b10101;
            exp_full = sign_extend_17_to_32(imm_val);
            
            $display("Test 5: negative_sign_extend (rd=0x%h, shamt=0x%h)", exp_rd, exp_shamt);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_full);
        end
        
        // =============================================
        // Test 6: All ones pattern
        // =============================================
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_full;
            
            // All ones
            imm_val = 17'h1FFFF;
            exp_rd = 5'b11111;
            exp_shamt = 5'b11111;
            exp_full = sign_extend_17_to_32(imm_val);
            
            $display("Test 6: all_ones (rd=0x%h, shamt=0x%h)", exp_rd, exp_shamt);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_full);
        end
        
        // =============================================
        // Test 7: Verify that lower bits [5:0] do not affect extraction
        // =============================================
        begin
            reg [16:0] imm_val;
            reg [4:0]  exp_rd;
            reg [4:0]  exp_shamt;
            reg [31:0] exp_full;
            
            // rd=5'b00110, shamt=5'b01001, lower bits all ones
            imm_val = 17'b0_00110_01001_11111;
            exp_rd = 5'b00110;
            exp_shamt = 5'b01001;
            exp_full = sign_extend_17_to_32(imm_val);
            
            $display("Test 7: lower_bits_ones (rd=0x%h, shamt=0x%h)", exp_rd, exp_shamt);
            drive_and_check(imm_val, exp_rd, exp_shamt, exp_full);
        end
        
        $display("PASS: [REQ_EXTRACT_FIELDS]");
        $finish;
    end

endmodule

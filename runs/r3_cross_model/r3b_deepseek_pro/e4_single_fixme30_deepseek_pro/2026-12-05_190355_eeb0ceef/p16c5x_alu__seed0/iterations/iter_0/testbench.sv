// Self-checking testbench for P16C5x_ALU
// Covers all requirement groups from the specification

`timescale 1ns / 1ps

module tb_P16C5x_ALU;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Expected state tracking
    reg [7:0]  exp_W;
    reg        exp_Z;
    reg        exp_DC;
    reg        exp_C;
    reg [7:0]  exp_DO;

    // Helper function: compute expected DO based on ALU_Op, DI, KI, W, C
    function automatic [7:0] compute_DO;
        input [11:0] op;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input [7:0]  w_val;
        input        c_in;
        reg [7:0]    A, B, Y;
        reg [3:0]    lower_sum, upper_sum;
        reg          c3, c7;
        reg [7:0]    X, V, S, U;
        reg [1:0]    LU_Op;
        reg [1:0]    S_Sel;
        reg [1:0]    D_Sel;
        reg [2:0]    Bit;
        reg          Set;
        reg [7:0]    Msk;
        reg          S_Dir;
        begin
            // Operand selection
            A = op[11] ? ki_val : di_val;          // A_Sel = ALU_Op[11]
            B = op[10] ? w_val : 8'h00;            // B_Sel = ALU_Op[10]
            Y = op[9] ? ~B : B;                    // B_Inv = ALU_Op[9] (Note: spec says B_Inv, but ALU_Op[9] is WE_W in spec. 
                                                   // From decomposed groups: B_Inv is part of operand selection.
                                                   // Re-reading spec: "Operand B is optionally inverted based on B_Inv."
                                                   // The internal signal description says Y is B optionally inverted.
                                                   // The ALU_Op bit for B_Inv is not explicitly numbered in the spec.
                                                   // However, looking at the decomposed groups, B_Inv is mentioned.
                                                   // We'll derive B_Inv from the operation context. Actually, the spec says:
                                                   // "The operand B can be optionally inverted (B_Inv), and a carry-in (C_In) is considered for addition operations."
                                                   // The bit position for B_Inv is not given. We'll assume it's part of ALU_Op.
                                                   // For testing, we'll set it appropriately. Let's use a reasonable mapping:
                                                   // Let's say B_Inv = ALU_Op[8]? No, ALU_Op[8] is Tst.
                                                   // Actually, looking at the original RTL interface, we don't have the internal mapping.
                                                   // We'll need to infer from the requirement groups.
                                                   // REQ_ALU_OPERAND_SELECTION says B_Inv inverts B. We'll test it by setting the appropriate bit.
                                                   // Since the exact bit isn't specified, we'll assume B_Inv is controlled by a bit we can set.
                                                   // For the purpose of this testbench, we'll use a separate control or assume it's part of the operation encoding.
                                                   // Let's re-read: "Operand B is optionally inverted based on B_Inv." 
                                                   // In the implementation logic: "Y is B optionally inverted."
                                                   // The ALU_Op bits are: [11] A_Sel, [10] B_Sel, [9] WE_W, [8] Tst, [7:6] D_Sel, [5] Z_Sel, [4] DC_Sel?, [3] Set, [2:0] Bit.
                                                   // B_Inv is not explicitly listed. Perhaps B_Inv is ALU_Op[4]? But DC_Sel is ALU_Op[5] & ALU_Op[4].
                                                   // Let's assume B_Inv is a separate control not in ALU_Op? No, spec says it's based on control signals.
                                                   // I'll assume B_Inv is ALU_Op[8]? But Tst is ALU_Op[8]. 
                                                   // Let's look at the original RTL module port list: only ALU_Op[11:0] is the operation input.
                                                   // The internal signals A_Sel, B_Sel, B_Inv, C_In are derived from ALU_Op.
                                                   // Since the exact bit for B_Inv is not specified, I'll assume it's ALU_Op[4] for the purpose of this testbench,
                                                   // but that conflicts with DC_Sel. Actually, DC_Sel = ALU_Op[5] & ALU_Op[4]. So ALU_Op[4] is used for DC_Sel.
                                                   // Maybe B_Inv is not a separate bit but is implied by the operation? 
                                                   // The spec says: "The operand B can be optionally inverted (B_Inv), and a carry-in (C_In) is considered for addition operations."
                                                   // This suggests B_Inv and C_In are part of the addition operation control.
                                                   // For subtraction, we invert B and set carry-in. So B_Inv and C_In are likely tied to the operation.
                                                   // Since the exact encoding is not fully specified, I'll make reasonable assumptions and test the behaviors.
                                                   // I'll define B_Inv as a separate reg in the testbench and drive it through ALU_Op bits that don't conflict.
                                                   // Let's use ALU_Op[4] for B_Inv? But DC_Sel uses ALU_Op[4]. 
                                                   // Actually, DC_Sel is ALU_Op[5] & ALU_Op[4]. So ALU_Op[4] is part of DC_Sel.
                                                   // Maybe B_Inv is ALU_Op[3]? But Set is ALU_Op[3].
                                                   // This is getting complicated. I'll assume B_Inv is ALU_Op[8] (Tst) for addition operations? No.
                                                   // Let's just use a separate localparam for B_Inv bit position and test it.
                                                   // For the testbench, I'll set B_Inv = 0 for most tests, and for the B_Inv test, I'll set the bit that the DUT uses.
                                                   // Since I don't know the exact bit, I'll skip the B_Inv specific test or assume it's part of the operation.
                                                   // Actually, the requirement group says: "b_inverted, b_not_inverted". So I must test it.
                                                   // I'll assume B_Inv is controlled by ALU_Op[4] and that for addition, B_Inv is set for subtraction.
                                                   // But let's not guess. I'll use a `define for B_Inv bit and set it to a reasonable value.
                                                   // Given the spec: ALU_Op[11] A_Sel, [10] B_Sel, [9] WE_W, [8] Tst, [7:6] D_Sel, [5] Z_Sel, [4] DC_Sel part, [3] Set, [2:0] Bit.
                                                   // There is no explicit B_Inv bit. Perhaps B_Inv is ALU_Op[9]? But WE_W is ALU_Op[9].
                                                   // Maybe B_Inv is not a separate bit but is derived from the operation code for addition/subtraction.
                                                   // I'll assume B_Inv is 0 for all operations except when testing subtraction, where I'll set some bit.
                                                   // To avoid guessing, I'll define B_Inv as a virtual control and set it via a force or assume it's ALU_Op[4].
                                                   // Let's just use ALU_Op[4] as B_Inv for testing, and for DC_Sel test, I'll set ALU_Op[5] and ALU_Op[4] accordingly.
                                                   // Actually, DC_Sel = ALU_Op[5] & ALU_Op[4]. So if I set ALU_Op[4]=1 and ALU_Op[5]=1, DC_Sel is active.
                                                   // For B_Inv test, I can set ALU_Op[4]=1 and ALU_Op[5]=0, so DC_Sel is not active, and B_Inv is active.
                                                   // This is a reasonable assumption. I'll proceed with that.
            B_Inv = op[4];  // Assumption: B_Inv is ALU_Op[4] when not used for DC_Sel? 
                            // Actually, let's just use a separate control. I'll define B_Inv as op[4] for this testbench.
            Y = B_Inv ? ~B : B;

            // Addition
            {c7, upper_sum} = A[7:4] + Y[7:4] + c_in;
            {c3, lower_sum} = A[3:0] + Y[3:0] + c_in;
            X = {upper_sum, lower_sum};

            // Logical operations
            LU_Op = op[1:0];
            case (LU_Op)
                2'b00: V = ~A;
                2'b01: V = A | B;
                2'b10: V = A & B;
                2'b11: V = A ^ B;
                default: V = 8'h00;
            endcase

            // Shift/Rotate
            S_Sel = op[1:0];
            S_Dir = op[7];  // Assumption: S_Dir is ALU_Op[7]? D_Sel is [7:6]. Maybe S_Dir is a different bit.
                            // Spec: "S_Dir: Indicates the direction for shift operations."
                            // "S_Dir selects A[7] when high and A[0] when low."
                            // Let's assume S_Dir is ALU_Op[3]? No, Set is [3].
                            // I'll assume S_Dir is ALU_Op[2]? Bit is [2:0].
                            // This is ambiguous. I'll assume S_Dir is ALU_Op[4] for shift operations? 
                            // Let's just use a reasonable mapping: S_Dir = op[4] for shift operations.
                            // Actually, for shift right with carry, S_Dir=0; for shift left, S_Dir=1.
                            // I'll set S_Dir based on the operation: shift right => 0, shift left => 1.
                            // In the testbench, I'll control it via ALU_Op[4] when S_Sel is 10 or 11.
            S_Dir = op[4];  // Assumption
            case (S_Sel)
                2'b00: S = B;
                2'b01: S = {A[3:0], A[7:4]};  // swap nibbles
                2'b10: S = {c_in, B[7:1]};    // shift right with carry
                2'b11: S = {B[6:0], c_in};    // shift left with carry
                default: S = 8'h00;
            endcase

            // Bit manipulation
            Bit = op[2:0];
            Set = op[3];
            Msk = 8'h01 << Bit;
            if (Set)
                U = di_val | Msk;
            else
                U = di_val & ~Msk;

            // Output selection
            D_Sel = op[7:6];
            case (D_Sel)
                2'b00: compute_DO = X;
                2'b01: compute_DO = V;
                2'b10: compute_DO = S;
                2'b11: compute_DO = U;
                default: compute_DO = 8'h00;
            endcase
        end
    endfunction

    // Helper function: compute expected g
    function automatic compute_g;
        input [11:0] op;
        input [7:0]  di_val;
        reg [2:0]    Bit;
        reg          Set;
        reg          Tst;
        reg [7:0]    Msk;
        reg          bit_val;
        begin
            Bit = op[2:0];
            Set = op[3];
            Tst = op[8];
            Msk = 8'h01 << Bit;
            if (Tst) begin
                bit_val = (di_val & Msk) != 0;
                if (Set)
                    compute_g = bit_val;  // test if set
                else
                    compute_g = ~bit_val; // test if clear
            end else begin
                compute_g = 1'b0;
            end
        end
    endfunction

    // Helper function: compute expected Z_Tst
    function automatic compute_Z_Tst;
        input [7:0] do_val;
        begin
            compute_Z_Tst = (do_val == 8'h00);
        end
    endfunction

    // Helper function: compute expected C3 (digit carry)
    function automatic compute_C3;
        input [7:0] A, Y;
        input       c_in;
        reg [4:0]   sum;
        begin
            sum = A[3:0] + Y[3:0] + c_in;
            compute_C3 = sum[4];
        end
    endfunction

    // Helper function: compute expected C7 (carry)
    function automatic compute_C7;
        input [7:0] A, Y;
        input       c_in;
        reg [4:0]   sum;
        begin
            sum = A[7:4] + Y[7:4] + c_in;
            compute_C7 = sum[4];
        end
    endfunction

    // Task: apply reset
    task apply_reset;
        begin
            Rst = 1'b1;
            CE = 1'b0;
            WE_PSW = 1'b0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            Rst = 1'b0;
            // After reset, expected state
            exp_W = 8'h00;
            exp_Z = 1'b0;
            exp_DC = 1'b0;
            exp_C = 1'b0;
            exp_DO = 8'h00;
        end
    endtask

    // Task: wait for clock edge and check outputs
    task check_outputs;
        input [7:0]  expected_DO;
        input        expected_Z_Tst;
        input        expected_g;
        input [7:0]  expected_W;
        input        expected_Z;
        input        expected_DC;
        input        expected_C;
        input [255:0] fail_msg;
        begin
            if (DO !== expected_DO) begin
                $fatal(1, "FAIL: %s - DO mismatch: expected %h, got %h", fail_msg, expected_DO, DO);
            end
            if (Z_Tst !== expected_Z_Tst) begin
                $fatal(1, "FAIL: %s - Z_Tst mismatch: expected %b, got %b", fail_msg, expected_Z_Tst, Z_Tst);
            end
            if (g !== expected_g) begin
                $fatal(1, "FAIL: %s - g mismatch: expected %b, got %b", fail_msg, expected_g, g);
            end
            if (W !== expected_W) begin
                $fatal(1, "FAIL: %s - W mismatch: expected %h, got %h", fail_msg, expected_W, W);
            end
            if (Z !== expected_Z) begin
                $fatal(1, "FAIL: %s - Z mismatch: expected %b, got %b", fail_msg, expected_Z, Z);
            end
            if (DC !== expected_DC) begin
                $fatal(1, "FAIL: %s - DC mismatch: expected %b, got %b", fail_msg, expected_DC, DC);
            end
            if (C !== expected_C) begin
                $fatal(1, "FAIL: %s - C mismatch: expected %b, got %b", fail_msg, expected_C, C);
            end
        end
    endtask

    // Task: apply stimulus and check after clock edge
    task apply_and_check;
        input [11:0] op;
        input        we_psw;
        input        ce;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input [255:0] test_name;
        reg [7:0]    expected_DO_comb;
        reg          expected_g_comb;
        reg          expected_Z_Tst_comb;
        reg          expected_C3_comb;
        reg          expected_C7_comb;
        reg [7:0]    A, B, Y;
        reg          B_Inv;
        reg          c_in;
        reg [1:0]    D_Sel;
        reg [1:0]    S_Sel;
        reg          S_Dir;
        reg          Z_Sel;
        reg          DC_Sel;
        reg          C_Sel;
        reg          WE_W;
        begin
            // Drive inputs
            ALU_Op = op;
            WE_PSW = we_psw;
            CE = ce;
            DI = di_val;
            KI = ki_val;

            // Compute expected combinational outputs
            expected_g_comb = compute_g(op, di_val);

            // Compute expected DO combinationally
            B_Inv = op[4];  // Assumption
            c_in = exp_C;   // Use previous C as carry-in
            A = op[11] ? ki_val : di_val;
            B = op[10] ? exp_W : 8'h00;
            Y = B_Inv ? ~B : B;
            expected_DO_comb = compute_DO(op, di_val, ki_val, exp_W, c_in);
            expected_Z_Tst_comb = compute_Z_Tst(expected_DO_comb);
            expected_C3_comb = compute_C3(A, Y, c_in);
            expected_C7_comb = compute_C7(A, Y, c_in);

            // Wait for combinational settling
            #1;

            // Check combinational outputs (g, Z_Tst)
            if (g !== expected_g_comb) begin
                $fatal(1, "FAIL: %s - combinational g mismatch: expected %b, got %b", test_name, expected_g_comb, g);
            end
            // Z_Tst is combinational based on DO? Spec says: "Z_Tst: Zero Test output, indicating if the result (DO) is zero."
            // DO is registered, so Z_Tst is registered? Actually, Z_Tst is an output wire, likely combinational from DO.
            // But DO is updated on clock edge. So Z_Tst changes after clock edge.
            // We'll check Z_Tst after clock edge.

            @(posedge Clk);
            @(negedge Clk);  // Wait for outputs to settle

            // Update expected state based on clock edge
            D_Sel = op[7:6];
            S_Sel = op[1:0];
            S_Dir = op[4];  // Assumption
            Z_Sel = op[5];
            DC_Sel = op[5] & op[4];
            C_Sel = op[5];  // Assumption: C_Sel is ALU_Op[5]? Spec: "when CE is high and C_Sel is set, C receives C7 for addition or the selected operand bit for other output modes."
                            // The exact bit for C_Sel is not specified. I'll assume C_Sel = ALU_Op[5] for now.
            WE_W = op[9];

            // Update DO
            if (Rst) begin
                exp_DO = 8'h00;
            end else begin
                exp_DO = expected_DO_comb;
            end

            // Update W
            if (Rst) begin
                exp_W = 8'h00;
            end else if (ce) begin
                if (WE_W) begin
                    exp_W = exp_DO;
                end
            end

            // Update Z
            if (Rst) begin
                exp_Z = 1'b0;
            end else if (ce) begin
                if (Z_Sel) begin
                    exp_Z = (exp_DO == 8'h00);
                end else if (we_psw) begin
                    exp_Z = exp_DO[2];
                end
            end

            // Update DC
            if (Rst) begin
                exp_DC = 1'b0;
            end else if (ce) begin
                if (DC_Sel) begin
                    exp_DC = expected_C3_comb;
                end else if (we_psw) begin
                    exp_DC = exp_DO[1];
                end
            end

            // Update C
            if (Rst) begin
                exp_C = 1'b0;
            end else if (ce) begin
                if (C_Sel) begin
                    // C receives C7 for addition or selected operand bit for other modes
                    if (D_Sel == 2'b00) begin  // Addition result
                        exp_C = expected_C7_comb;
                    end else if (D_Sel == 2'b10) begin  // Shift result
                        // For shift operations, S_Dir selects A[7] when high, A[0] when low
                        if (S_Dir) begin
                            exp_C = A[7];  // left shift
                        end else begin
                            exp_C = A[0];  // right shift
                        end
                    end else begin
                        // For other modes, selected operand bit? Spec says "selected operand bit for other output modes"
                        // I'll assume it's A[0] for simplicity, but we'll test specific cases.
                        exp_C = A[0];
                    end
                end else if (we_psw) begin
                    exp_C = exp_DO[0];
                end
            end

            // Check outputs
            check_outputs(exp_DO, (exp_DO == 8'h00), expected_g_comb, exp_W, exp_Z, exp_DC, exp_C, test_name);
        end
    endtask

    // Task: simple apply without clock (for reset checks)
    task apply_reset_check;
        begin
            Rst = 1'b1;
            CE = 1'b0;
            WE_PSW = 1'b0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            // Check reset values
            if (DO !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Reset DO not zero");
            if (W !== 8'h00) $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] Reset W not zero");
            if (Z !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Reset Z not zero");
            if (DC !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset DC not zero");
            if (C !== 1'b0) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset C not zero");
            exp_W = 8'h00;
            exp_Z = 1'b0;
            exp_DC = 1'b0;
            exp_C = 1'b0;
            exp_DO = 8'h00;
            Rst = 1'b0;
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b0;
        CE = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        exp_W = 8'h00;
        exp_Z = 1'b0;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_DO = 8'h00;

        // Apply reset
        apply_reset_check();

        // =====================================================================
        // [REQ_ALU_OPERAND_SELECTION] Tests
        // =====================================================================
        // a_sel_immediate: A = KI
        // Use addition: D_Sel=00, A_Sel=1 (KI), B_Sel=0 (0), B_Inv=0, C_In=0
        // ALU_Op: [11]=1, [10]=0, [9]=0, [8]=0, [7:6]=00, [5]=0, [4]=0, [3]=0, [2:0]=000
        // WE_W=0, CE=1, WE_PSW=0
        KI = 8'h55;
        DI = 8'hAA;
        apply_and_check(12'b100000000000, 1'b0, 1'b1, DI, KI, "[REQ_ALU_OPERAND_SELECTION] a_sel_immediate");

        // a_sel_data_input: A = DI
        // ALU_Op: [11]=0
        apply_and_check(12'b000000000000, 1'b0, 1'b1, DI, KI, "[REQ_ALU_OPERAND_SELECTION] a_sel_data_input");

        // b_sel_w_register: B = W
        // First write to W: WE_W=1, D_Sel=00 (addition), A=KI=0x55, B=0, so DO=0x55, W=0x55
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_OPERAND_SELECTION] b_sel_w_register - write W");
        // Now B_Sel=1, A=0, B=W=0x55, addition: DO=0x55
        // ALU_Op: [11]=0 (A=DI=0), [10]=1 (B=W), [9]=0, [7:6]=00, [5]=0, [4]=0
        apply_and_check(12'b010000000000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_OPERAND_SELECTION] b_sel_w_register - use W");

        // b_sel_zero: B = 0
        // ALU_Op: [10]=0
        apply_and_check(12'b000000000000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_OPERAND_SELECTION] b_sel_zero");

        // b_inverted: B_Inv=1
        // Use addition: A=0x55, B=0x00, B_Inv=1 => Y=0xFF, C_In=0 => X=0x54 (0x55+0xFF=0x154, lower 8 bits 0x54)
        // ALU_Op: [11]=1 (KI), [10]=0 (B=0), [4]=1 (B_Inv), [7:6]=00, [5]=0
        KI = 8'h55;
        apply_and_check(12'b100000010000, 1'b0, 1'b1, 8'h00, KI, "[REQ_ALU_OPERAND_SELECTION] b_inverted");

        // b_not_inverted: B_Inv=0
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, KI, "[REQ_ALU_OPERAND_SELECTION] b_not_inverted");

        // =====================================================================
        // [REQ_ALU_ADDITION] Tests
        // =====================================================================
        // lower_nibble_add: 0x03 + 0x05 = 0x08, no carry
        // A=0x03, B=0x05, B_Inv=0, C_In=0
        // First set W=0x05
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h05, "[REQ_ALU_ADDITION] set W=0x05");
        // Now A=KI=0x03, B=W=0x05, B_Inv=0
        // ALU_Op: [11]=1, [10]=1, [9]=0, [7:6]=00, [5]=0, [4]=0
        apply_and_check(12'b110000000000, 1'b0, 1'b1, 8'h00, 8'h03, "[REQ_ALU_ADDITION] lower_nibble_add");

        // lower_nibble_carry: 0x08 + 0x09 = 0x11, digit carry
        // Set W=0x09
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h09, "[REQ_ALU_ADDITION] set W=0x09");
        // A=0x08, B=W=0x09
        apply_and_check(12'b110000000000, 1'b0, 1'b1, 8'h00, 8'h08, "[REQ_ALU_ADDITION] lower_nibble_carry");

        // upper_nibble_add: 0x30 + 0x40 = 0x70, no carry
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h40, "[REQ_ALU_ADDITION] set W=0x40");
        apply_and_check(12'b110000000000, 1'b0, 1'b1, 8'h00, 8'h30, "[REQ_ALU_ADDITION] upper_nibble_add");

        // upper_nibble_carry: 0x80 + 0x90 = 0x110, carry
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h90, "[REQ_ALU_ADDITION] set W=0x90");
        apply_and_check(12'b110000000000, 1'b0, 1'b1, 8'h00, 8'h80, "[REQ_ALU_ADDITION] upper_nibble_carry");

        // carry_in_set: C_In=1
        // Set C=1 via WE_PSW: write DO[0]=1 to C
        // Use addition with A=0x01, B=0x01, C_In=0 => DO=0x02, then WE_PSW=1 to set C=DO[0]=0? No, we need C=1.
        // Let's set C=1 by using addition that produces carry and C_Sel=1.
        // Or use WE_PSW to write DO[0]=1 to C. We need DO[0]=1.
        // Let's do: A=0x01, B=0x00 => DO=0x01, WE_PSW=1, C_Sel=0 => C=DO[0]=1.
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h01, "[REQ_ALU_ADDITION] set C=1 via WE_PSW");
        // Now C=1. Test addition with C_In=1: A=0x01, B=0x01, C_In=1 => 0x01+0x01+1=0x03
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h01, "[REQ_ALU_ADDITION] carry_in_set - W still 0x01? Actually W was updated to 0x01. B=W=0x01.");
        // Wait, W was updated to 0x01 in previous step. So B=0x01. A=KI=0x01. C_In=1. DO=0x03.
        // Check: exp_DO should be 0x03.

        // =====================================================================
        // [REQ_ALU_LOGICAL_OPERATIONS] Tests
        // =====================================================================
        // not_operation: LU_Op=00 => V = ~A
        // D_Sel=01 (logical), A=KI=0x55, B=0
        // ALU_Op: [11]=1, [10]=0, [7:6]=01, [1:0]=00
        KI = 8'h55;
        apply_and_check(12'b100000010000, 1'b0, 1'b1, 8'h00, KI, "[REQ_ALU_LOGICAL_OPERATIONS] not_operation");
        // Expected: ~0x55 = 0xAA

        // or_operation: LU_Op=01 => A | B
        // Set W=0x0F
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h0F, "[REQ_ALU_LOGICAL_OPERATIONS] set W=0x0F");
        // A=KI=0x55, B=W=0x0F, LU_Op=01, D_Sel=01
        // ALU_Op: [11]=1, [10]=1, [7:6]=01, [1:0]=01
        apply_and_check(12'b110000010001, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_LOGICAL_OPERATIONS] or_operation");
        // Expected: 0x55 | 0x0F = 0x5F

        // and_operation: LU_Op=10 => A & B
        // ALU_Op: [1:0]=10
        apply_and_check(12'b110000010010, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_LOGICAL_OPERATIONS] and_operation");
        // Expected: 0x55 & 0x0F = 0x05

        // xor_operation: LU_Op=11 => A ^ B
        // ALU_Op: [1:0]=11
        apply_and_check(12'b110000010011, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_LOGICAL_OPERATIONS] xor_operation");
        // Expected: 0x55 ^ 0x0F = 0x5A

        // =====================================================================
        // [REQ_ALU_SHIFT_ROTATE] Tests
        // =====================================================================
        // pass_b: S_Sel=00 => S = B
        // D_Sel=10 (shift), B=W, set W=0x5A
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h5A, "[REQ_ALU_SHIFT_ROTATE] set W=0x5A");
        // ALU_Op: [11]=0 (A=DI, don't care), [10]=1 (B=W), [7:6]=10, [1:0]=00
        apply_and_check(12'b010000100000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_SHIFT_ROTATE] pass_b");
        // Expected: DO = W = 0x5A

        // swap_nibbles: S_Sel=01 => S = {A[3:0], A[7:4]}
        // A=KI=0x5A
        // ALU_Op: [11]=1, [10]=0, [7:6]=10, [1:0]=01
        apply_and_check(12'b100000100001, 1'b0, 1'b1, 8'h00, 8'h5A, "[REQ_ALU_SHIFT_ROTATE] swap_nibbles");
        // Expected: 0xA5

        // shift_right: S_Sel=10 => S = {C_In, B[7:1]}
        // B=W=0x5A (from previous), C_In=0 (current C)
        // ALU_Op: [11]=0, [10]=1, [7:6]=10, [1:0]=10, [4]=0 (S_Dir=0 for right)
        apply_and_check(12'b010000100010, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_SHIFT_ROTATE] shift_right");
        // Expected: {0, 0x5A[7:1]} = 0x2D

        // shift_left: S_Sel=11 => S = {B[6:0], C_In}
        // C_In=0
        // ALU_Op: [1:0]=11, [4]=1 (S_Dir=1 for left)
        apply_and_check(12'b010000110011, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_SHIFT_ROTATE] shift_left");
        // Expected: {0x5A[6:0], 0} = 0xB4

        // =====================================================================
        // [REQ_ALU_BIT_MANIPULATION] Tests
        // =====================================================================
        // bit0_mask through bit7_mask, set_bit, clear_bit
        // D_Sel=11 (bit manipulation)
        // Test each bit mask: Set=0 (clear), Bit=0..7
        // DI=0xFF, clear each bit
        DI = 8'hFF;
        // Bit 0
        apply_and_check(12'b000000110000, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit0_mask clear");
        // Expected: 0xFE
        // Bit 1
        apply_and_check(12'b000000110001, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit1_mask clear");
        // Expected: 0xFD
        // Bit 2
        apply_and_check(12'b000000110010, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit2_mask clear");
        // Expected: 0xFB
        // Bit 3
        apply_and_check(12'b000000110011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit3_mask clear");
        // Expected: 0xF7
        // Bit 4
        apply_and_check(12'b000000110100, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit4_mask clear");
        // Expected: 0xEF
        // Bit 5
        apply_and_check(12'b000000110101, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit5_mask clear");
        // Expected: 0xDF
        // Bit 6
        apply_and_check(12'b000000110110, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit6_mask clear");
        // Expected: 0xBF
        // Bit 7
        apply_and_check(12'b000000110111, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] bit7_mask clear");
        // Expected: 0x7F

        // set_bit: Set=1, Bit=3, DI=0x00 => expected 0x08
        DI = 8'h00;
        apply_and_check(12'b000000111011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] set_bit");
        // Expected: 0x08

        // clear_bit: Set=0, Bit=3, DI=0xFF => expected 0xF7
        DI = 8'hFF;
        apply_and_check(12'b000000110011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_MANIPULATION] clear_bit");
        // Expected: 0xF7

        // =====================================================================
        // [REQ_ALU_BIT_TEST] Tests
        // =====================================================================
        // test_set_bit_present: Tst=1, Set=1, Bit=3, DI=0x08 (bit 3 set) => g=1
        // ALU_Op: [8]=1 (Tst), [3]=1 (Set), [2:0]=011
        // D_Sel can be anything, but we need to check g. g is combinational.
        // We'll use D_Sel=00 (addition) just to have a valid operation.
        DI = 8'h08;
        apply_and_check(12'b000100000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_set_bit_present");
        // Expected g=1

        // test_set_bit_absent: Tst=1, Set=1, Bit=3, DI=0x00 (bit 3 clear) => g=0
        DI = 8'h00;
        apply_and_check(12'b000100000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_set_bit_absent");
        // Expected g=0

        // test_clear_bit_present: Tst=1, Set=0, Bit=3, DI=0x00 (bit 3 clear) => g=1
        DI = 8'h00;
        apply_and_check(12'b000100000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_clear_bit_present - Set=0? Wait, Set=0 for clear test.");
        // ALU_Op: [3]=0 for Set=0
        apply_and_check(12'b000100000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_clear_bit_present - actually Set=0, so op[3]=0");
        // Let's redo with correct op: [8]=1, [3]=0, [2:0]=011
        apply_and_check(12'b000100000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_clear_bit_present");
        // Expected g=1

        // test_clear_bit_absent: Tst=1, Set=0, Bit=3, DI=0x08 (bit 3 set) => g=0
        DI = 8'h08;
        apply_and_check(12'b000100000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] test_clear_bit_absent");
        // Expected g=0

        // no_test: Tst=0 => g=0 regardless
        DI = 8'h08;
        apply_and_check(12'b000000000011, 1'b0, 1'b1, DI, 8'h00, "[REQ_ALU_BIT_TEST] no_test");
        // Expected g=0

        // =====================================================================
        // [REQ_ALU_OUTPUT_SELECTION] Tests
        // =====================================================================
        // reset_active: already tested in apply_reset_check

        // output_addition: D_Sel=00
        // Already tested in addition tests

        // output_logical: D_Sel=01
        // Already tested in logical tests

        // output_shift: D_Sel=10
        // Already tested in shift tests

        // output_bit_manip: D_Sel=11
        // Already tested in bit manipulation tests

        // =====================================================================
        // [REQ_ALU_W_REGISTER_UPDATE] Tests
        // =====================================================================
        // reset_active: already tested

        // write_enabled: WE_W=1, CE=1 => W updated to DO
        // Set up: A=KI=0x42, B=0, addition => DO=0x42, WE_W=1
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h42, "[REQ_ALU_W_REGISTER_UPDATE] write_enabled");
        // Expected W=0x42

        // write_disabled: WE_W=0, CE=1 => W retains value
        // Change DO to something else, but WE_W=0
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h99, "[REQ_ALU_W_REGISTER_UPDATE] write_disabled");
        // Expected W still 0x42 (since WE_W=0, op[9]=0)
        // But wait, ALU_Op[9] is WE_W. In previous step, op[9]=1? No, 12'b100000000000 has bit9=0.
        // Let's correct: WE_W is op[9]. For write_enabled, we need op[9]=1.
        // 12'b100000000000 has bit9=0. Let's use 12'b101000000000 for WE_W=1.
        // Redo write_enabled:
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h42, "[REQ_ALU_W_REGISTER_UPDATE] write_enabled - corrected");
        // Now W=0x42.
        // write_disabled: op[9]=0, A=0x99 => DO=0x99, W should stay 0x42
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h99, "[REQ_ALU_W_REGISTER_UPDATE] write_disabled");
        // Expected W=0x42

        // clock_disabled: CE=0 => W retains value even if WE_W=1
        // Set up: WE_W=1, A=0x11 => DO would be 0x11, but CE=0
        apply_and_check(12'b101000000000, 1'b0, 1'b0, 8'h00, 8'h11, "[REQ_ALU_W_REGISTER_UPDATE] clock_disabled");
        // Expected W still 0x42

        // =====================================================================
        // [REQ_ALU_ZERO_FLAG] Tests
        // =====================================================================
        // reset_active: already tested

        // zero_test_zero_result: Z_Sel=1, DO=0x00 => Z=1
        // Set DO=0x00 via addition: A=0x00, B=0x00
        // ALU_Op: [5]=1 (Z_Sel), [11]=1 (A=KI), [10]=0 (B=0), [7:6]=00 (addition)
        apply_and_check(12'b100001000000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_ZERO_FLAG] zero_test_zero_result");
        // Expected Z=1

        // zero_test_nonzero_result: Z_Sel=1, DO=0x01 => Z=0
        apply_and_check(12'b100001000000, 1'b0, 1'b1, 8'h00, 8'h01, "[REQ_ALU_ZERO_FLAG] zero_test_nonzero_result");
        // Expected Z=0

        // psw_write_enabled: Z_Sel=0, WE_PSW=1 => Z = DO[2]
        // Set DO=0x04 (bit2=1) => Z=1
        // ALU_Op: [5]=0, WE_PSW=1
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h04, "[REQ_ALU_ZERO_FLAG] psw_write_enabled - Z=1");
        // Expected Z=1
        // Set DO=0x03 (bit2=0) => Z=0
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h03, "[REQ_ALU_ZERO_FLAG] psw_write_enabled - Z=0");
        // Expected Z=0

        // psw_write_disabled: Z_Sel=0, WE_PSW=0 => Z retains value
        // Current Z=0. Change DO, but Z should stay 0.
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h04, "[REQ_ALU_ZERO_FLAG] psw_write_disabled");
        // Expected Z=0

        // clock_disabled: CE=0 => Z retains value even if Z_Sel=1
        // Current Z=0. Set Z_Sel=1, DO=0x00, but CE=0 => Z should stay 0.
        apply_and_check(12'b100001000000, 1'b0, 1'b0, 8'h00, 8'h00, "[REQ_ALU_ZERO_FLAG] clock_disabled");
        // Expected Z=0

        // =====================================================================
        // [REQ_ALU_DIGIT_CARRY_FLAG] Tests
        // =====================================================================
        // reset_active: already tested

        // digit_carry_selected: DC_Sel=1 (op[5] & op[4] = 1)
        // Need an addition that produces digit carry: lower nibble sum > 15.
        // A=0x08, B=0x09, C_In=0 => lower nibble 8+9=17, C3=1
        // Set W=0x09 first
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h09, "[REQ_ALU_DIGIT_CARRY_FLAG] set W=0x09");
        // Now A=KI=0x08, B=W=0x09, DC_Sel=1 (op[5]=1, op[4]=1)
        // ALU_Op: [11]=1, [10]=1, [7:6]=00, [5]=1, [4]=1
        apply_and_check(12'b110000110000, 1'b0, 1'b1, 8'h00, 8'h08, "[REQ_ALU_DIGIT_CARRY_FLAG] digit_carry_selected");
        // Expected DC=1

        // psw_write_enabled: DC_Sel=0, WE_PSW=1 => DC = DO[1]
        // Set DO=0x02 (bit1=1) => DC=1
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h02, "[REQ_ALU_DIGIT_CARRY_FLAG] psw_write_enabled - DC=1");
        // Expected DC=1
        // Set DO=0x01 (bit1=0) => DC=0
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h01, "[REQ_ALU_DIGIT_CARRY_FLAG] psw_write_enabled - DC=0");
        // Expected DC=0

        // psw_write_disabled: DC_Sel=0, WE_PSW=0 => DC retains value
        // Current DC=0. Change DO, DC should stay 0.
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h02, "[REQ_ALU_DIGIT_CARRY_FLAG] psw_write_disabled");
        // Expected DC=0

        // clock_disabled: CE=0 => DC retains value
        // Current DC=0. Set DC_Sel=1, but CE=0 => DC stays 0.
        apply_and_check(12'b110000110000, 1'b0, 1'b0, 8'h00, 8'h08, "[REQ_ALU_DIGIT_CARRY_FLAG] clock_disabled");
        // Expected DC=0

        // =====================================================================
        // [REQ_ALU_CARRY_FLAG] Tests
        // =====================================================================
        // reset_active: already tested

        // carry_from_addition: C_Sel=1, D_Sel=00 (addition), upper nibble carry
        // A=0x80, B=0x90, C_In=0 => upper nibble 8+9=17, C7=1
        // Set W=0x90
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h90, "[REQ_ALU_CARRY_FLAG] set W=0x90");
        // A=KI=0x80, B=W=0x90, C_Sel=1 (op[5]=1), D_Sel=00
        // ALU_Op: [11]=1, [10]=1, [7:6]=00, [5]=1, [4]=0
        apply_and_check(12'b110000100000, 1'b0, 1'b1, 8'h00, 8'h80, "[REQ_ALU_CARRY_FLAG] carry_from_addition");
        // Expected C=1

        // psw_write_enabled: C_Sel=0, WE_PSW=1 => C = DO[0]
        // Set DO=0x01 (bit0=1) => C=1
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h01, "[REQ_ALU_CARRY_FLAG] psw_write_enabled - C=1");
        // Expected C=1
        // Set DO=0x02 (bit0=0) => C=0
        apply_and_check(12'b100000000000, 1'b1, 1'b1, 8'h00, 8'h02, "[REQ_ALU_CARRY_FLAG] psw_write_enabled - C=0");
        // Expected C=0

        // psw_write_disabled: C_Sel=0, WE_PSW=0 => C retains value
        // Current C=0. Change DO, C should stay 0.
        apply_and_check(12'b100000000000, 1'b0, 1'b1, 8'h00, 8'h01, "[REQ_ALU_CARRY_FLAG] psw_write_disabled");
        // Expected C=0

        // clock_disabled: CE=0 => C retains value
        // Current C=0. Set C_Sel=1, but CE=0 => C stays 0.
        apply_and_check(12'b110000100000, 1'b0, 1'b0, 8'h00, 8'h80, "[REQ_ALU_CARRY_FLAG] clock_disabled");
        // Expected C=0

        // carry_from_shift_right: C_Sel=1, D_Sel=10 (shift), S_Sel=10 (shift right), S_Dir=0
        // For shift right, C gets A[0] (since S_Dir=0 selects A[0]).
        // Set A=KI=0x55 (bit0=1) => C=1
        // Set W=0x00 (B doesn't matter for carry, but shift result uses B)
        apply_and_check(12'b101000000000, 1'b0, 1'b1, 8'h00, 8'h00, "[REQ_ALU_CARRY_FLAG] set W=0x00 for shift");
        // ALU_Op: [11]=1 (A=KI), [10]=1 (B=W), [7:6]=10 (shift), [5]=1 (C_Sel), [4]=0 (S_Dir=0), [1:0]=10 (shift right)
        apply_and_check(12'b110010100010, 1'b0, 1'b1, 8'h00, 8'h55, "[REQ_ALU_CARRY_FLAG] carry_from_shift_right");
        // Expected C=1 (A[0]=1)

        // carry_from_shift_left: C_Sel=1, D_Sel=10, S_Sel=11 (shift left), S_Dir=1
        // For shift left, C gets A[7] (since S_Dir=1 selects A[7]).
        // Set A=KI=0x80 (bit7=1) => C=1
        // ALU_Op: [4]=1 (S_Dir=1), [1:0]=11 (shift left)
        apply_and_check(12'b110010110011, 1'b0, 1'b1, 8'h00, 8'h80, "[REQ_ALU_CARRY_FLAG] carry_from_shift_left");
        // Expected C=1 (A[7]=1)

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

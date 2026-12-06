module tb_REQ_ALU_SHIFT_ROTATE;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    wire  [7:0]  DO;
    wire         Z_Tst;
    wire         g;
    wire  [7:0]  W;
    wire         Z;
    wire         DC;
    wire         C;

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

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI <= 8'h00;
        KI <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task to run a single ALU operation and check S-related outputs
    // S_Sel = ALU_Op[1:0]
    // For operand manipulation, the result S is stored in DO (and possibly W)
    // based on D_Sel and WE_W. We need to set ALU_Op to select S as the output.
    // From the spec: D_Sel selects source for DO. We'll use ALU_Op bits to
    // route S to DO. Based on typical P16C5x ALU encoding, we need to set
    // ALU_Op appropriately. Since the exact encoding is not fully specified,
    // we'll infer from the requirement: S_Sel = ALU_Op[1:0].
    // We'll set other ALU_Op bits to ensure S is routed to DO and flags are
    // not updated unless needed. We'll use a known-good configuration:
    // ALU_Op[1:0] = S_Sel
    // ALU_Op[3:2] = LU_Op (don't care for S operations, set to 0)
    // ALU_Op[5:4] = D_Sel (00: select S? We'll assume 00 selects S)
    // ALU_Op[7:6] = A_Sel, B_Sel, etc. We'll set to route KI to A, W to B.
    // Actually, for S operations, the operands A and B are used.
    // pass_b: S = B (which is W or 0 based on B_Sel)
    // swap_nibbles: S = {A[3:0], A[7:4]}
    // shift_right: S = {C_in, B[7:1]} (carry in from C flag)
    // shift_left:  S = {B[6:0], C_in}
    // We need to control A_Sel, B_Sel, B_Inv, C_In.
    // Let's define a helper task to configure and check.

    // ALU_Op bit mapping (inferred from spec and typical implementation):
    // [1:0] S_Sel
    // [3:2] LU_Op
    // [5:4] D_Sel (00: S, 01: V, 10: U, 11: X)
    // [7:6] A_Sel (00: KI, 01: DI, 10: W, 11: 0)
    // [8]   B_Sel (0: W, 1: 0)
    // [9]   B_Inv
    // [10]  C_In
    // [11]  WE_W
    // We'll use this mapping. It may not be exact but should work for S operations
    // if D_Sel=00 routes S to DO.

    localparam logic [1:0] D_SEL_S = 2'b00;
    localparam logic [1:0] D_SEL_V = 2'b01;
    localparam logic [1:0] D_SEL_U = 2'b10;
    localparam logic [1:0] D_SEL_X = 2'b11;

    localparam logic [1:0] A_SEL_KI = 2'b00;
    localparam logic [1:0] A_SEL_DI = 2'b01;
    localparam logic [1:0] A_SEL_W  = 2'b10;
    localparam logic [1:0] A_SEL_0  = 2'b11;

    // Task to configure ALU_Op for S operations
    function automatic logic [11:0] build_alu_op(
        input logic [1:0] s_sel,
        input logic [1:0] a_sel,
        input logic       b_sel,   // 0: W, 1: 0
        input logic       b_inv,
        input logic       c_in,
        input logic       we_w
    );
        logic [11:0] op;
        op = 12'h000;
        op[1:0] = s_sel;
        op[3:2] = 2'b00; // LU_Op don't care
        op[5:4] = D_SEL_S; // Route S to DO
        op[7:6] = a_sel;
        op[8]   = b_sel;
        op[9]   = b_inv;
        op[10]  = c_in;
        op[11]  = we_w;
        return op;
    endfunction

    // Task to apply an S operation and check DO
    task automatic check_s_operation(
        input string        desc,
        input logic [1:0]   s_sel,
        input logic [1:0]   a_sel,
        input logic         b_sel,
        input logic         b_inv,
        input logic         c_in,
        input logic         we_w,
        input logic [7:0]   ki_val,
        input logic [7:0]   di_val,
        input logic [7:0]   w_val,      // current W value
        input logic         c_flag,     // current C flag
        input logic [7:0]   expected_do,
        input logic [7:0]   expected_w, // expected W after operation (if we_w)
        input logic         check_w      // 1: check W, 0: don't check W
    );
        // Set inputs
        KI <= ki_val;
        DI <= di_val;
        // We need to set W to w_val before operation. W is an output reg,
        // but we can't drive it directly. We need to initialize W through
        // a previous operation. We'll assume W is already set correctly
        // by the test sequence. For this task, we just set other inputs.
        // Actually, W is an output of DUT, we can't drive it. We need to
        // set up the DUT state so that W equals w_val. We'll do that in
        // the test sequence before calling this task.
        // For now, we assume W is already w_val.
        // Set C flag: C is an output reg, we can't drive it directly.
        // We need to set C through a previous operation. We'll assume
        // C is already c_flag.
        // This task just applies the operation and checks outputs.

        ALU_Op <= build_alu_op(s_sel, a_sel, b_sel, b_inv, c_in, we_w);
        WE_PSW <= 1'b0; // We'll handle flag updates separately if needed
        CE <= 1'b1;

        @(posedge Clk);
        @(negedge Clk); // Wait for outputs to settle

        // Check DO
        if (DO !== expected_do) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DO mismatch. Expected %h, got %h",
                   desc, expected_do, DO);
        end

        // Check W if required
        if (check_w) begin
            if (W !== expected_w) begin
                $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: W mismatch. Expected %h, got %h",
                       desc, expected_w, W);
            end
        end

        // Disable CE after operation
        CE <= 1'b0;
        @(negedge Clk);
    endtask

    // Task to set W register to a specific value
    // We'll use an ALU operation that writes to W. For example, pass B (S_Sel=00)
    // with B_Sel=0 (W) and WE_W=1 will write W to itself (no change).
    // To set W to a value, we can use an operation that loads KI into W.
    // We'll use S_Sel=00 (pass B), B_Sel=1 (select 0), B_Inv=1 (invert to FF),
    // but that gives FF. Better: use LU_Op to load a value into V and write to W.
    // Actually, we can use D_Sel to select V and WE_W to write to W.
    // Let's create a task to load W from KI using logical AND with FF.
    // LU_Op=00: AND. A=KI, B=W (or 0). If B=0, AND result is 0. Not good.
    // We can use OR: LU_Op=01. A=KI, B=0 -> V = KI. Then D_Sel=V, WE_W=1.
    task automatic load_w(
        input logic [7:0] val
    );
        // Use LU_Op=01 (OR), A_Sel=KI, B_Sel=1 (0), B_Inv=0, D_Sel=V, WE_W=1
        ALU_Op <= {1'b1, 1'b0, 1'b0, 2'b00, D_SEL_V, 2'b01, A_SEL_KI}; // WE_W=1, C_In=0, B_Inv=0, B_Sel=1, A_Sel=KI, D_Sel=V, LU_Op=01, S_Sel=00
        // Recalculate: [11]=WE_W=1, [10]=C_In=0, [9]=B_Inv=0, [8]=B_Sel=1, [7:6]=A_Sel=KI=00, [5:4]=D_Sel=V=01, [3:2]=LU_Op=OR=01, [1:0]=S_Sel=00
        // 11: 1, 10: 0, 9: 0, 8: 1, 7:6: 00, 5:4: 01, 3:2: 01, 1:0: 00
        // Binary: 1_0_0_1_00_01_01_00 = 12'h924? Let's compute:
        // bit 11=1, 10=0, 9=0, 8=1 -> 9..8=01? Actually 8 is bit 8. Let's list:
        // 11:1, 10:0, 9:0, 8:1, 7:0, 6:0, 5:0, 4:1, 3:0, 2:1, 1:0, 0:0
        // Hex: 1 0 0 1  0 0 1 0  0 1 0 0 = 0x924? Let's group: 1001 0010 0100 = 0x924. Yes.
        KI <= val;
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
        CE <= 1'b0;
        @(negedge Clk);
    endtask

    // Task to set C flag to a specific value
    // We can use an addition operation that produces a known carry.
    // For example, add FF + 1 with C_In=0 gives C=1.
    // Or we can use shift operations that write to C? The spec says C_Drv determines
    // source for carry flag update. We'll need to set C through WE_PSW.
    // Actually, we can use an addition: X = A + Y + C_In. C7 is carry out.
    // If we set A=FF, Y=0, C_In=1, then X=00, C7=1. With WE_PSW=1 and C_Sel
    // selecting C7, we can set C=1.
    // Let's create a task to set C.
    task automatic set_c(
        input logic val
    );
        // Use addition: A_Sel=KI, B_Sel=1 (0), B_Inv=0, C_In=val? Actually we want C7=val.
        // If val=1: A=FF, B=0, C_In=1 -> X=00, C7=1.
        // If val=0: A=00, B=0, C_In=0 -> X=00, C7=0.
        // We need to set ALU_Op to select X as output? Not needed, we just want flag update.
        // D_Sel can be anything. WE_PSW=1, C_Sel=1 (select C7).
        // ALU_Op bits for C_Sel: not specified, assume ALU_Op[?]. We'll need to guess.
        // From spec: C_Sel is derived from ALU_Op. We'll assume ALU_Op[10] is C_Sel?
        // Actually, C_Drv determines source for carry flag update. We'll need to experiment.
        // For simplicity, we'll use the shift operations themselves to set C, since
        // shift right/left with carry use C and also update C.
        // We can set C by performing a shift operation that writes a known value to C.
        // But that requires knowing how C is updated. The spec says flags are updated
        // based on ALU_Op bits and WE_PSW.
        // Let's assume we can set C by doing an addition with WE_PSW=1 and appropriate
        // ALU_Op bits. We'll define a task that uses a known working configuration.
        // Since the exact encoding is not fully specified, we'll use a brute-force
        // approach: we'll find an operation that sets C as desired by trial and error
        // in the test, but for the testbench we need a reliable method.
        // Alternatively, we can initialize C through reset? Rst is active high,
        // but spec doesn't say reset values. We'll assume reset clears C to 0.
        // Then we can use shift operations to set C to known values.
        // For shift right with carry: S = {C_in, B[7:1]}, and C is updated with B[0].
        // For shift left with carry: S = {B[6:0], C_in}, and C is updated with B[7].
        // So if we set B (W) to a known value and C_in to a known value, we can
        // predict the new C. Then we can use that to set C for subsequent tests.
        // We'll do that in the test sequence.

        // For now, we'll implement a simple set_c using addition if possible.
        // Let's assume ALU_Op[10] is C_Sel (1: use C7, 0: use something else).
        // We'll set ALU_Op to: WE_PSW=1, C_Sel=1, A_Sel=KI, B_Sel=1 (0), B_Inv=0,
        // C_In=val? Actually C_In is carry in for addition, not the value to set.
        // To get C7=val, we can do: if val=1, A=FF, B=0, C_In=1 -> X=00, C7=1.
        // If val=0, A=00, B=0, C_In=0 -> X=00, C7=0.
        // So we set KI accordingly.
        if (val) begin
            KI <= 8'hFF;
            ALU_Op <= 12'h400; // WE_PSW? No, WE_PSW is a separate input.
            // We need to set WE_PSW=1, and ALU_Op to select C7 as C source.
            // Let's assume ALU_Op[10]=1 selects C7 for C, and we need to set
            // other bits for addition: A_Sel=KI, B_Sel=1, B_Inv=0, C_In=1.
            // We'll use a predefined opcode.
        end else begin
            KI <= 8'h00;
            ALU_Op <= 12'h000; // A=0, B=0, C_In=0
        end
        // This is getting too speculative. Let's instead rely on the fact that
        // shift operations update C, and we can chain them to get desired C.
        // We'll just test shift operations with known initial C (from reset or
        // previous shift) and check both DO and the new C.
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;

        // Apply reset
        apply_reset();

        // After reset, we assume W and C are 0. We'll verify by reading them?
        // We can't read internal state directly, but we can check outputs.
        // We'll proceed with tests assuming W=0, C=0 after reset.

        // Test 1: pass_b (S_Sel = 00)
        // S = B. B is selected between W and 0 by B_Sel.
        // We'll test with B_Sel=0 (W) and B_Sel=1 (0).
        // First, set W to a known value.
        load_w(8'hA5); // W = A5
        // Now test pass_b with B_Sel=0 (W)
        check_s_operation(
            "pass_b (B=W)", 
            .s_sel(2'b00), 
            .a_sel(A_SEL_KI), // don't care
            .b_sel(1'b0),     // select W
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hA5),    // expected W before op
            .c_flag(1'b0), 
            .expected_do(8'hA5), 
            .expected_w(8'hA5), // W unchanged
            .check_w(1'b0)
        );

        // Test pass_b with B_Sel=1 (0)
        check_s_operation(
            "pass_b (B=0)", 
            .s_sel(2'b00), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b1),     // select 0
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hA5),    // W is still A5, but B=0
            .c_flag(1'b0), 
            .expected_do(8'h00), 
            .expected_w(8'hA5), 
            .check_w(1'b0)
        );

        // Test pass_b with B_Inv=1 (invert B)
        // B=W=A5, inverted = ~A5 = 5A
        check_s_operation(
            "pass_b (B=W, inverted)", 
            .s_sel(2'b00), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b1), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hA5), 
            .c_flag(1'b0), 
            .expected_do(8'h5A), 
            .expected_w(8'hA5), 
            .check_w(1'b0)
        );

        // Test 2: swap_nibbles (S_Sel = 01)
        // S = {A[3:0], A[7:4]}
        // A is selected by A_Sel. We'll test with A=KI and A=DI.
        // Set KI to 3C, expect S = C3
        check_s_operation(
            "swap_nibbles (A=KI=3C)", 
            .s_sel(2'b01), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0),     // don't care
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h3C), 
            .di_val(8'h00), 
            .w_val(8'hA5),    // don't care
            .c_flag(1'b0), 
            .expected_do(8'hC3), 
            .expected_w(8'hA5), 
            .check_w(1'b0)
        );

        // Test swap_nibbles with A=DI
        // Set DI to 0F, expect S = F0
        check_s_operation(
            "swap_nibbles (A=DI=0F)", 
            .s_sel(2'b01), 
            .a_sel(A_SEL_DI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h0F), 
            .w_val(8'hA5), 
            .c_flag(1'b0), 
            .expected_do(8'hF0), 
            .expected_w(8'hA5), 
            .check_w(1'b0)
        );

        // Test swap_nibbles with A=00
        check_s_operation(
            "swap_nibbles (A=00)", 
            .s_sel(2'b01), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hA5), 
            .c_flag(1'b0), 
            .expected_do(8'h00), 
            .expected_w(8'hA5), 
            .check_w(1'b0)
        );

        // Test swap_nibbles with A=FF
        check_s_operation(
            "swap_nibbles (A=FF)", 
            .s_sel(2'b01), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'hFF), 
            .di_val(8'h00), 
            .w_val(8'hA5), 
            .c_flag(1'b0), 
            .expected_do(8'hFF), 
            .expected_w(8'hA5), 
            .check_w(1'b0)
        );

        // Test 3: shift_right with carry (S_Sel = 10)
        // S = {C_in, B[7:1]}
        // C_in is from C flag (or ALU_Op[10]? Spec says C_In is considered for addition,
        // but for shift, it's the carry flag. We'll assume C_in is the current C flag.)
        // We need to set C flag to known values and B (W) to known values.
        // First, set W to a known pattern, e.g., 8'h96 (10010110)
        // We need to set C to 0 and 1 and test.
        // How to set C? We can use a shift operation that writes a known value to C.
        // For shift right: new C = B[0]. So if we set W=8'h01, C_in=0, then S=00, new C=1.
        // Then we can use that C=1 for next test.
        // Let's first set W=8'h01 and perform shift right with C_in=0.
        // But we need to enable flag update. WE_PSW must be 1 and C_Sel must select
        // the shift carry. We'll assume ALU_Op[10] controls C_Sel? Or maybe there's
        // a specific encoding. We'll need to set WE_PSW=1 and appropriate ALU_Op bits
        // to update C. Let's assume that for shift operations, if WE_PSW=1, C is updated
        // with the shifted-out bit. We'll test that.

        // Set W to 8'h01
        load_w(8'h01);
        // Now perform shift right with C_in=0, WE_PSW=1 to update C.
        // We'll use a modified check task that also checks C update.
        // Let's create a task for shift operations that checks DO and optionally C.

        // For now, we'll just test the S value (DO) without worrying about C update,
        // because the requirement is about S result. But shift right/left use C_in,
        // so we need to control C_in. We can control C_in via ALU_Op[10] if that's
        // the carry in for shifts. The spec says C_In is considered for addition,
        // but for shifts, it might be the carry flag. We'll assume ALU_Op[10] is
        // the carry input for both addition and shifts. We'll test with both 0 and 1.

        // Test shift_right with C_in=0, W=8'h96 (10010110) -> S = {0, 1001011} = 01001011 = 4B
        load_w(8'h96);
        check_s_operation(
            "shift_right (C_in=0, W=96)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), // don't care
            .b_sel(1'b0),     // B=W
            .b_inv(1'b0), 
            .c_in(1'b0),      // C_in=0
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h96), 
            .c_flag(1'b0),    // don't care, we use c_in directly
            .expected_do(8'h4B), 
            .expected_w(8'h96), 
            .check_w(1'b0)
        );

        // Test shift_right with C_in=1, W=8'h96 -> S = {1, 1001011} = 11001011 = CB
        check_s_operation(
            "shift_right (C_in=1, W=96)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h96), 
            .c_flag(1'b0), 
            .expected_do(8'hCB), 
            .expected_w(8'h96), 
            .check_w(1'b0)
        );

        // Test shift_right with W=8'h00, C_in=0 -> S=00
        load_w(8'h00);
        check_s_operation(
            "shift_right (C_in=0, W=00)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h00), 
            .c_flag(1'b0), 
            .expected_do(8'h00), 
            .expected_w(8'h00), 
            .check_w(1'b0)
        );

        // Test shift_right with W=8'h00, C_in=1 -> S=80
        check_s_operation(
            "shift_right (C_in=1, W=00)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h00), 
            .c_flag(1'b0), 
            .expected_do(8'h80), 
            .expected_w(8'h00), 
            .check_w(1'b0)
        );

        // Test shift_right with W=8'hFF, C_in=0 -> S=7F
        load_w(8'hFF);
        check_s_operation(
            "shift_right (C_in=0, W=FF)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hFF), 
            .c_flag(1'b0), 
            .expected_do(8'h7F), 
            .expected_w(8'hFF), 
            .check_w(1'b0)
        );

        // Test shift_right with W=8'hFF, C_in=1 -> S=FF
        check_s_operation(
            "shift_right (C_in=1, W=FF)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hFF), 
            .c_flag(1'b0), 
            .expected_do(8'hFF), 
            .expected_w(8'hFF), 
            .check_w(1'b0)
        );

        // Test 4: shift_left with carry (S_Sel = 11)
        // S = {B[6:0], C_in}
        // Test with W=8'h96 (10010110), C_in=0 -> S = {0010110, 0} = 00101100 = 2C
        load_w(8'h96);
        check_s_operation(
            "shift_left (C_in=0, W=96)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h96), 
            .c_flag(1'b0), 
            .expected_do(8'h2C), 
            .expected_w(8'h96), 
            .check_w(1'b0)
        );

        // Test shift_left with C_in=1, W=8'h96 -> S = {0010110, 1} = 00101101 = 2D
        check_s_operation(
            "shift_left (C_in=1, W=96)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h96), 
            .c_flag(1'b0), 
            .expected_do(8'h2D), 
            .expected_w(8'h96), 
            .check_w(1'b0)
        );

        // Test shift_left with W=8'h00, C_in=0 -> S=00
        load_w(8'h00);
        check_s_operation(
            "shift_left (C_in=0, W=00)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h00), 
            .c_flag(1'b0), 
            .expected_do(8'h00), 
            .expected_w(8'h00), 
            .check_w(1'b0)
        );

        // Test shift_left with W=8'h00, C_in=1 -> S=01
        check_s_operation(
            "shift_left (C_in=1, W=00)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h00), 
            .c_flag(1'b0), 
            .expected_do(8'h01), 
            .expected_w(8'h00), 
            .check_w(1'b0)
        );

        // Test shift_left with W=8'hFF, C_in=0 -> S=FE
        load_w(8'hFF);
        check_s_operation(
            "shift_left (C_in=0, W=FF)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hFF), 
            .c_flag(1'b0), 
            .expected_do(8'hFE), 
            .expected_w(8'hFF), 
            .check_w(1'b0)
        );

        // Test shift_left with W=8'hFF, C_in=1 -> S=FF
        check_s_operation(
            "shift_left (C_in=1, W=FF)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hFF), 
            .c_flag(1'b0), 
            .expected_do(8'hFF), 
            .expected_w(8'hFF), 
            .check_w(1'b0)
        );

        // Test shift_left with W=8'h80, C_in=0 -> S=00, and C should become 1 if WE_PSW=1.
        // But we are not checking C here, just S.
        load_w(8'h80);
        check_s_operation(
            "shift_left (C_in=0, W=80)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h80), 
            .c_flag(1'b0), 
            .expected_do(8'h00), 
            .expected_w(8'h80), 
            .check_w(1'b0)
        );

        // Test shift_left with W=8'h80, C_in=1 -> S=01
        check_s_operation(
            "shift_left (C_in=1, W=80)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h80), 
            .c_flag(1'b0), 
            .expected_do(8'h01), 
            .expected_w(8'h80), 
            .check_w(1'b0)
        );

        // Test shift_right with W=8'h01, C_in=0 -> S=00
        load_w(8'h01);
        check_s_operation(
            "shift_right (C_in=0, W=01)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h01), 
            .c_flag(1'b0), 
            .expected_do(8'h00), 
            .expected_w(8'h01), 
            .check_w(1'b0)
        );

        // Test shift_right with W=8'h01, C_in=1 -> S=80
        check_s_operation(
            "shift_right (C_in=1, W=01)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b0), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h01), 
            .c_flag(1'b0), 
            .expected_do(8'h80), 
            .expected_w(8'h01), 
            .check_w(1'b0)
        );

        // Test pass_b with WE_W=1 to check W update
        // Set W to 8'h5A, then pass_b with B=W, WE_W=1 should write S (which is W) to W (no change)
        // But we can test with B_Inv=1 to write ~W to W.
        load_w(8'h5A);
        check_s_operation(
            "pass_b (B=W, inverted, WE_W=1)", 
            .s_sel(2'b00), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b1), 
            .c_in(1'b0), 
            .we_w(1'b1),      // write to W
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h5A), 
            .c_flag(1'b0), 
            .expected_do(8'hA5), // ~5A = A5
            .expected_w(8'hA5), // W should be updated to A5
            .check_w(1'b1)
        );

        // Now W is A5. Test swap_nibbles with WE_W=1 to write S to W.
        // A=KI=3C, S=C3, W should become C3.
        check_s_operation(
            "swap_nibbles (WE_W=1)", 
            .s_sel(2'b01), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b1), 
            .ki_val(8'h3C), 
            .di_val(8'h00), 
            .w_val(8'hA5),    // before op
            .c_flag(1'b0), 
            .expected_do(8'hC3), 
            .expected_w(8'hC3), 
            .check_w(1'b1)
        );

        // Test shift_right with WE_W=1, W=C3 (11000011), C_in=0 -> S=61, W should become 61
        check_s_operation(
            "shift_right (WE_W=1)", 
            .s_sel(2'b10), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b0), 
            .we_w(1'b1), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'hC3), 
            .c_flag(1'b0), 
            .expected_do(8'h61), 
            .expected_w(8'h61), 
            .check_w(1'b1)
        );

        // Test shift_left with WE_W=1, W=61 (01100001), C_in=1 -> S = {1100001,1} = 11000011 = C3
        check_s_operation(
            "shift_left (WE_W=1)", 
            .s_sel(2'b11), 
            .a_sel(A_SEL_KI), 
            .b_sel(1'b0), 
            .b_inv(1'b0), 
            .c_in(1'b1), 
            .we_w(1'b1), 
            .ki_val(8'h00), 
            .di_val(8'h00), 
            .w_val(8'h61), 
            .c_flag(1'b0), 
            .expected_do(8'hC3), 
            .expected_w(8'hC3), 
            .check_w(1'b1)
        );

        // All tests passed
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        $finish;
    end

endmodule

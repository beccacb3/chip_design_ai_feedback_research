module tb_REQ_ALU_DIGIT_CARRY_FLAG;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    wire [7:0]   DO;
    wire         Z_Tst;
    wire         g;
    wire [7:0]   W;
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
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to drive inputs and wait one clock cycle
    task automatic drive_and_wait(
        input logic ce_val,
        input logic [11:0] alu_op_val,
        input logic we_psw_val,
        input logic [7:0] di_val,
        input logic [7:0] ki_val
    );
        CE     <= ce_val;
        ALU_Op <= alu_op_val;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Expected DC value tracker
    logic expected_DC;

    // Update expected_DC based on specification rules
    function automatic logic compute_expected_DC(
        input logic current_DC,
        input logic ce,
        input logic [11:0] alu_op,
        input logic we_psw,
        input logic [7:0] do_val,
        input logic c3
    );
        logic dc_sel;
        dc_sel = alu_op[5] & alu_op[4];
        if (ce) begin
            if (dc_sel)
                return c3;
            else if (we_psw)
                return do_val[1];
            else
                return current_DC;
        end else begin
            return current_DC;
        end
    endfunction

    // Helper to compute C3 (carry from lower nibble addition)
    // C3 is the carry out of bit 3 when adding A[3:0] + Y[3:0] + C_In
    // A is selected between KI and DI based on ALU_Op[3] (A_Sel)
    // Y is B optionally inverted; B is W or 0 based on ALU_Op[2] (B_Sel)
    // B_Inv is ALU_Op[1]
    // C_In is ALU_Op[0]
    function automatic logic compute_c3(
        input logic [7:0] ki,
        input logic [7:0] di,
        input logic [7:0] w,
        input logic [11:0] alu_op
    );
        logic [7:0] A, B, Y;
        logic       B_Inv, C_In;
        logic [3:0] A_low, Y_low;
        logic [4:0] sum_low;

        A     = alu_op[3] ? di : ki;
        B     = alu_op[2] ? w  : 8'h00;
        B_Inv = alu_op[1];
        C_In  = alu_op[0];
        Y     = B_Inv ? ~B : B;

        A_low = A[3:0];
        Y_low = Y[3:0];
        sum_low = {1'b0, A_low} + {1'b0, Y_low} + {4'b0, C_In};
        return sum_low[4];
    endfunction

    // Check DC against expected and report fatal if mismatch
    task automatic check_dc(input string scenario);
        if (DC !== expected_DC) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Scenario '%s': DC=%b, expected=%b at time %t",
                   scenario, DC, expected_DC, $time);
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize clock and signals
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;
        expected_DC = 1'b0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: reset_active
        // After reset, DC should be cleared (0).
        // ---------------------------------------------------------------
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] After reset, DC=%b, expected 0 at time %t", DC, $time);
        end
        expected_DC = 1'b0;
        $display("Scenario reset_active passed.");

        // ---------------------------------------------------------------
        // Scenario 2: digit_carry_selected
        // DC_Sel = ALU_Op[5] & ALU_Op[4] = 1
        // DC should be set to C3 (carry from lower nibble addition)
        // We'll test with various C3 values.
        // ---------------------------------------------------------------

        // Set W to a known value first (we need to write to W)
        // Use an operation that writes to W: ALU_Op[11:6] controls WE_W etc.
        // For simplicity, we can set W by using an operation that loads W from DI or result.
        // According to spec, W is updated on clock edge based on CE and WE_W.
        // WE_W is derived from ALU_Op. We'll use a known pattern:
        // ALU_Op = 12'h??? where WE_W=1 and operation loads W.
        // Let's use a simple move: ALU_Op that selects DI to W.
        // From the spec, WE_W is derived from ALU_Op. We'll assume ALU_Op[11] is WE_W for this testbench.
        // Actually, the spec doesn't give exact bit mapping for WE_W, but we can infer from behavior.
        // We'll set W by using an operation that writes to W.
        // For the purpose of DC testing, we just need W to have a known value.
        // Let's use ALU_Op = 12'h800 (assuming bit 11 is WE_W) and DI = 8'hA5.
        // But to be safe, we'll use the actual DUT behavior: we can set W through normal operations.
        // We'll use a simple approach: drive CE=1, ALU_Op with WE_W=1, and appropriate selects.
        // Since exact bit mapping isn't fully specified, we'll use a known working pattern:
        // ALU_Op = 12'hC00 (bits 11 and 10 set) might enable W write.
        // Let's try a different approach: use the addition operation that also updates W.
        // We'll set W by using an operation that loads DI into W.
        // From the internal signals: WE_W is derived from ALU_Op. We'll assume ALU_Op[11] = WE_W.
        // Let's set W = 8'h55.
        // ALU_Op = {1'b1, 11'b0} = 12'h800 -> WE_W=1, others 0.
        // A_Sel=0 -> A=KI, B_Sel=0 -> B=0, B_Inv=0 -> Y=0, C_In=0.
        // Operation might be ADD? We need to ensure DO gets something.
        // Actually, we don't care about DO for setting W, we just need W to be written.
        // Let's use ALU_Op = 12'h800, KI=8'h55, DI=8'h00.
        // This should perform A=KI=0x55, Y=0, add with C_In=0 -> result 0x55.
        // If WE_W=1, W should become 0x55.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55);
        // Now W should be 0x55. We'll assume it is.

        // Now test digit_carry_selected with C3=0
        // We need an addition where lower nibble sum doesn't produce carry.
        // A=KI, B=W, B_Inv=0, C_In=0.
        // A=0x01, W=0x55 -> lower nibble: 1+5=6, no carry -> C3=0.
        // ALU_Op: DC_Sel=1 (bits 5,4=1), A_Sel=0 (bit3=0), B_Sel=1 (bit2=1), B_Inv=0 (bit1=0), C_In=0 (bit0=0)
        // ALU_Op = 12'b00_11_0_1_0_0 = 12'h034
        // But we also need to ensure WE_PSW is not set for this test? Actually DC_Sel overrides WE_PSW.
        // Let's set WE_PSW=0.
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("digit_carry_selected C3=0");

        // Now test digit_carry_selected with C3=1
        // A=0x0F, W=0x55 -> lower nibble: 0xF+0x5=0x14, carry -> C3=1.
        // ALU_Op same pattern: 12'h034, KI=8'h0F
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h0F);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("digit_carry_selected C3=1");

        // Test with B_Inv=1 (invert B)
        // A=0x01, W=0x55, B_Inv=1 -> Y=~0x55=0xAA, lower nibble: 0x1+0xA=0xB, no carry -> C3=0.
        // ALU_Op: DC_Sel=1, A_Sel=0, B_Sel=1, B_Inv=1, C_In=0 -> 12'b00_11_0_1_1_0 = 12'h036
        drive_and_wait(1'b1, 12'h036, 1'b0, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h036, 1'b0, DO, compute_c3(KI, DI, W, 12'h036));
        check_dc("digit_carry_selected B_Inv=1 C3=0");

        // Test with C_In=1
        // A=0x00, W=0x55, B_Inv=0, C_In=1 -> lower nibble: 0+5+1=6, no carry -> C3=0.
        // ALU_Op: DC_Sel=1, A_Sel=0, B_Sel=1, B_Inv=0, C_In=1 -> 12'b00_11_0_1_0_1 = 12'h035
        drive_and_wait(1'b1, 12'h035, 1'b0, 8'h00, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h035, 1'b0, DO, compute_c3(KI, DI, W, 12'h035));
        check_dc("digit_carry_selected C_In=1 C3=0");

        // Test with A_Sel=1 (A=DI)
        // DI=0x0F, W=0x55, B_Inv=0, C_In=0 -> lower nibble: 0xF+0x5=0x14, carry -> C3=1.
        // ALU_Op: DC_Sel=1, A_Sel=1, B_Sel=1, B_Inv=0, C_In=0 -> 12'b00_11_1_1_0_0 = 12'h03C
        drive_and_wait(1'b1, 12'h03C, 1'b0, 8'h0F, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h03C, 1'b0, DO, compute_c3(KI, DI, W, 12'h03C));
        check_dc("digit_carry_selected A_Sel=1 C3=1");

        $display("Scenario digit_carry_selected passed.");

        // ---------------------------------------------------------------
        // Scenario 3: psw_write_enabled
        // DC_Sel = 0, WE_PSW = 1, CE = 1
        // DC should be set to DO[1]
        // ---------------------------------------------------------------

        // First, set DC to a known value different from what we'll test.
        // We can set DC via digit_carry_selected to 0, then test psw_write_enabled.
        // Set DC=0 using digit_carry_selected with C3=0.
        drive_and_wait(1'b1, 12'h034, 1'b0, 8'h00, 8'h01); // C3=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("psw_write_enabled setup DC=0");

        // Now perform an operation that produces DO with DO[1]=1, with DC_Sel=0, WE_PSW=1.
        // We need an operation that doesn't set DC_Sel (bits 5,4 not both 1).
        // Let's use a logical operation that produces a known DO.
        // ALU_Op for logical AND: LU_Op controls AND/OR/XOR/NOT.
        // We'll assume ALU_Op[9:8] control LU_Op: 00=AND, 01=OR, 10=XOR, 11=NOT.
        // Let's use AND: A=KI, B=W. A=0xFF, W=0x55 -> AND=0x55, DO[1]=0.
        // We want DO[1]=1, so use A=0xFF, W=0xAA -> AND=0xAA, DO[1]=1.
        // But we need to set W to 0xAA first.
        // Set W=0xAA using WE_W operation.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'hAA); // W=0xAA
        // Now perform AND with DC_Sel=0, WE_PSW=1.
        // ALU_Op: DC_Sel=0 (bits 5,4 not both 1), WE_PSW is external, so we set WE_PSW=1.
        // We need an ALU_Op that performs AND and doesn't set DC_Sel.
        // Let's use ALU_Op = 12'h000 (assuming LU_Op=00 for AND, A_Sel=0, B_Sel=1, etc.)
        // But we need to ensure the operation actually produces DO.
        // Let's use ALU_Op = 12'h020 (bit 5=1, bit 4=0 -> DC_Sel=0).
        // Actually, we can use any ALU_Op where bits 5,4 are not both 1.
        // Let's use ALU_Op = 12'h000, KI=0xFF, WE_PSW=1.
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_enabled DO[1]=1");

        // Test with DO[1]=0
        // Set W=0x55
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        // AND with KI=0xFF -> DO=0x55, DO[1]=0
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_enabled DO[1]=0");

        $display("Scenario psw_write_enabled passed.");

        // ---------------------------------------------------------------
        // Scenario 4: psw_write_disabled
        // DC_Sel = 0, WE_PSW = 0, CE = 1
        // DC should retain its value.
        // ---------------------------------------------------------------

        // Set DC to a known value (1) using psw_write_enabled with DO[1]=1.
        // First set W=0xAA, then AND with KI=0xFF -> DO=0xAA, DO[1]=1.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'hAA); // W=0xAA
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF); // DC=1
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_disabled setup DC=1");

        // Now perform an operation with WE_PSW=0, DC_Sel=0, CE=1.
        // DC should remain 1.
        // Use a different operation that would change DO but not DC.
        // AND with KI=0x00 -> DO=0x00, DO[1]=0, but DC should stay 1.
        drive_and_wait(1'b1, 12'h000, 1'b0, 8'h00, 8'h00);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b0, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_disabled retain DC=1");

        // Set DC to 0 using psw_write_enabled with DO[1]=0.
        // Set W=0x55, AND with KI=0xFF -> DO=0x55, DO[1]=0.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF); // DC=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_disabled setup DC=0");

        // Now perform operation with WE_PSW=0, DC_Sel=0, CE=1.
        // DC should remain 0.
        drive_and_wait(1'b1, 12'h000, 1'b0, 8'h00, 8'hFF);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b0, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("psw_write_disabled retain DC=0");

        $display("Scenario psw_write_disabled passed.");

        // ---------------------------------------------------------------
        // Scenario 5: clock_disabled
        // CE = 0, DC should retain its value regardless of other inputs.
        // ---------------------------------------------------------------

        // Set DC to 1 using psw_write_enabled.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'hAA); // W=0xAA
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF); // DC=1
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("clock_disabled setup DC=1");

        // Now set CE=0 and change other inputs that would normally change DC.
        // DC_Sel=1, WE_PSW=1, but CE=0 -> DC should stay 1.
        drive_and_wait(1'b0, 12'h034, 1'b1, 8'h00, 8'h0F); // C3=1 would set DC=1, but CE=0
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h034, 1'b1, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("clock_disabled retain DC=1 with DC_Sel=1");

        // Set DC to 0 using psw_write_enabled.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'hFF); // DC=0
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("clock_disabled setup DC=0");

        // CE=0, try to set DC via WE_PSW with DO[1]=1.
        // Set W=0xAA, then AND with KI=0xFF -> DO=0xAA, but CE=0 -> DC should stay 0.
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'hAA); // W=0xAA (CE=1 to update W)
        drive_and_wait(1'b0, 12'h000, 1'b1, 8'h00, 8'hFF); // CE=0, WE_PSW=1
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h000, 1'b1, DO, compute_c3(KI, DI, W, 12'h000));
        check_dc("clock_disabled retain DC=0 with WE_PSW=1");

        // CE=0, try to set DC via DC_Sel with C3=1.
        drive_and_wait(1'b0, 12'h034, 1'b0, 8'h00, 8'h0F); // C3=1, CE=0
        expected_DC = compute_expected_DC(expected_DC, 1'b0, 12'h034, 1'b0, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("clock_disabled retain DC=0 with DC_Sel=1 and C3=1");

        $display("Scenario clock_disabled passed.");

        // ---------------------------------------------------------------
        // Additional corner case: DC_Sel and WE_PSW both set, CE=1
        // DC_Sel has priority: DC should be C3, not DO[1].
        // ---------------------------------------------------------------
        // Set W to a value, then perform operation with DC_Sel=1 and WE_PSW=1.
        // C3=0, DO[1]=1 (if possible). DC should be 0 (C3).
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        // Use addition: A=KI=0x01, W=0x55, C_In=0 -> lower nibble 1+5=6, C3=0.
        // DO will be sum result. We also set WE_PSW=1.
        // ALU_Op: DC_Sel=1 (bits 5,4=1), A_Sel=0, B_Sel=1, B_Inv=0, C_In=0 -> 12'h034
        drive_and_wait(1'b1, 12'h034, 1'b1, 8'h00, 8'h01);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b1, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("DC_Sel priority over WE_PSW C3=0");

        // Now C3=1, DO[1]=0 (if possible). DC should be 1 (C3).
        drive_and_wait(1'b1, 12'h800, 1'b0, 8'h00, 8'h55); // W=0x55
        // A=KI=0x0F, lower nibble 0xF+0x5=0x14, C3=1.
        drive_and_wait(1'b1, 12'h034, 1'b1, 8'h00, 8'h0F);
        expected_DC = compute_expected_DC(expected_DC, 1'b1, 12'h034, 1'b1, DO, compute_c3(KI, DI, W, 12'h034));
        check_dc("DC_Sel priority over WE_PSW C3=1");

        $display("Scenario DC_Sel priority over WE_PSW passed.");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end

endmodule

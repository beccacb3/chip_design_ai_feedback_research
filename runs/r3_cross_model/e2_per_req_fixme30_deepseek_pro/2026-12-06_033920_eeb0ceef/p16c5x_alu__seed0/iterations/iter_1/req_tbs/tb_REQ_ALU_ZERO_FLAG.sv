module tb_REQ_ALU_ZERO_FLAG;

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

    // Task to apply reset
    task automatic apply_reset;
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task to drive inputs and capture a clock edge
    task automatic drive_and_capture(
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

    // Expected value tracking
    logic expected_Z;

    // Update expected Z based on specification
    function automatic void update_expected_Z(
        input logic ce_val,
        input logic [11:0] alu_op_val,
        input logic we_psw_val,
        input logic [7:0] do_val,
        input logic z_tst_val,
        input logic current_z
    );
        if (ce_val) begin
            if (alu_op_val[5]) begin
                // Z_Sel set: Z gets Z_Tst
                expected_Z = z_tst_val;
            end else if (we_psw_val) begin
                // WE_PSW set: Z gets DO[2]
                expected_Z = do_val[2];
            end else begin
                // Z retains its value
                expected_Z = current_z;
            end
        end else begin
            // CE low: Z retains its value
            expected_Z = current_z;
        end
    endfunction

    // Check Z flag against expected value
    task automatic check_z(
        input string scenario
    );
        if (Z !== expected_Z) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Scenario '%s' - Z mismatch. Expected %b, got %b",
                   scenario, expected_Z, Z);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Apply reset and verify Z is cleared
        apply_reset();
        expected_Z = 1'b0;
        check_z("reset_active");

        // ------------------------------------------------------------
        // Scenario: zero_test_zero_result
        // Z_Sel = 1, DO = 0 => Z_Tst = 1 => Z should become 1
        // ------------------------------------------------------------
        drive_and_capture(1'b1, 12'h020, 1'b0, 8'h00, 8'h00);
        update_expected_Z(1'b1, 12'h020, 1'b0, DO, Z_Tst, Z);
        check_z("zero_test_zero_result");

        // ------------------------------------------------------------
        // Scenario: zero_test_nonzero_result
        // Z_Sel = 1, DO != 0 => Z_Tst = 0 => Z should become 0
        // ------------------------------------------------------------
        drive_and_capture(1'b1, 12'h020, 1'b0, 8'h55, 8'h00);
        update_expected_Z(1'b1, 12'h020, 1'b0, DO, Z_Tst, Z);
        check_z("zero_test_nonzero_result");

        // ------------------------------------------------------------
        // Scenario: psw_write_enabled
        // Z_Sel = 0, WE_PSW = 1 => Z gets DO[2]
        // ------------------------------------------------------------
        drive_and_capture(1'b1, 12'h000, 1'b1, 8'h04, 8'h00);
        update_expected_Z(1'b1, 12'h000, 1'b1, DO, Z_Tst, Z);
        check_z("psw_write_enabled");

        // Test with DO[2]=0
        drive_and_capture(1'b1, 12'h000, 1'b1, 8'hFB, 8'h00);
        update_expected_Z(1'b1, 12'h000, 1'b1, DO, Z_Tst, Z);
        check_z("psw_write_enabled_bit2_zero");

        // ------------------------------------------------------------
        // Scenario: psw_write_disabled
        // Z_Sel = 0, WE_PSW = 0 => Z retains its value
        // ------------------------------------------------------------
        // First, set Z to a known value via psw_write_enabled.
        drive_and_capture(1'b1, 12'h000, 1'b1, 8'h04, 8'h00);
        update_expected_Z(1'b1, 12'h000, 1'b1, DO, Z_Tst, Z);
        check_z("psw_write_disabled_setup");

        // Now disable writes and change DI; Z should retain.
        drive_and_capture(1'b1, 12'h000, 1'b0, 8'hFB, 8'h00);
        update_expected_Z(1'b1, 12'h000, 1'b0, DO, Z_Tst, Z);
        check_z("psw_write_disabled");

        // ------------------------------------------------------------
        // Scenario: clock_disabled
        // CE = 0 => Z retains its value regardless of other inputs
        // ------------------------------------------------------------
        // Set Z to a known value first.
        drive_and_capture(1'b1, 12'h000, 1'b1, 8'h04, 8'h00);
        update_expected_Z(1'b1, 12'h000, 1'b1, DO, Z_Tst, Z);
        check_z("clock_disabled_setup");

        // Now disable CE and try to change Z via WE_PSW and Z_Sel.
        drive_and_capture(1'b0, 12'h020, 1'b1, 8'h00, 8'h00);
        update_expected_Z(1'b0, 12'h020, 1'b1, DO, Z_Tst, Z);
        check_z("clock_disabled");

        // Also test with WE_PSW=0, CE=0
        drive_and_capture(1'b0, 12'h000, 1'b0, 8'hFB, 8'h00);
        update_expected_Z(1'b0, 12'h000, 1'b0, DO, Z_Tst, Z);
        check_z("clock_disabled_psw_off");

        // ------------------------------------------------------------
        // Additional corner: Z_Sel and WE_PSW both set
        // Specification: if Z_Sel is set, Z gets Z_Tst regardless of WE_PSW.
        // ------------------------------------------------------------
        drive_and_capture(1'b1, 12'h020, 1'b1, 8'h55, 8'h00);
        update_expected_Z(1'b1, 12'h020, 1'b1, DO, Z_Tst, Z);
        check_z("z_sel_overrides_psw");

        // All checks passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

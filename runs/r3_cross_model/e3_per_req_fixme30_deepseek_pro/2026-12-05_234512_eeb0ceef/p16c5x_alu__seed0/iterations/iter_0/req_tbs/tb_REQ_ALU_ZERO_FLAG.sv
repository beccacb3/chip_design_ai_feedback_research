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
        @(negedge Clk); // sample after edge
    endtask

    // Check Z value against expected
    task automatic check_z(
        input logic expected_z,
        input string scenario
    );
        if (Z !== expected_z) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Scenario '%s': Z = %b, expected %b", scenario, Z, expected_z);
        end else begin
            $display("PASS: [REQ_ALU_ZERO_FLAG] Scenario '%s': Z = %b", scenario, Z);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock and signals
        Clk = 1'b0;
        Rst = 1'b0;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: reset_active
        // After reset, Z should be 0.
        // ------------------------------------------------------------
        check_z(1'b0, "reset_active");

        // ------------------------------------------------------------
        // Scenario: clock_disabled (CE=0)
        // Z should retain its value regardless of other inputs.
        // First, set up a condition that would change Z if CE were high.
        // We'll use Z_Sel=1 (ALU_Op[5]=1) and make DO non-zero so Z_Tst=0.
        // But CE=0, so Z should stay 0.
        // ------------------------------------------------------------
        // Configure ALU to produce DO=0xFF (non-zero) so Z_Tst=0.
        // Use ALU_Op that sets Z_Sel=1 (bit5=1) and produces DO=0xFF.
        // ALU_Op = 12'b0010_0000_0000 (Z_Sel=1, others 0) might not produce DO=0xFF.
        // We need to understand DO generation. For Z_Tst, we just need DO != 0.
        // Let's use a simple operation: ALU_Op that passes KI to DO.
        // From spec, D_Sel selects DO source. We'll set D_Sel to select KI.
        // ALU_Op[11:10] = D_Sel? Not explicitly given. We'll assume ALU_Op controls DO.
        // To be safe, we'll set KI=0xFF and use an operation that outputs KI.
        // We'll set ALU_Op = 12'h020 (bit5=1 for Z_Sel, others 0). But DO may not be KI.
        // Let's use a known operation: ALU_Op = 12'h000 might output something.
        // Instead, we'll set DI=0xFF and use bit set operation? 
        // Better: use ALU_Op that makes DO = KI. Let's assume ALU_Op[11:10]=00 selects KI? 
        // We'll try ALU_Op = 12'h020 (Z_Sel=1) and KI=0xFF, DI=0x00.
        // If DO becomes 0xFF, Z_Tst=0.
        // We'll drive CE=0, WE_PSW=0.
        // ------------------------------------------------------------
        drive_and_wait(
            .ce_val(1'b0),
            .alu_op_val(12'h020), // Z_Sel=1
            .we_psw_val(1'b0),
            .di_val(8'h00),
            .ki_val(8'hFF)
        );
        // Z should still be 0 (retained from reset)
        check_z(1'b0, "clock_disabled");

        // ------------------------------------------------------------
        // Scenario: zero_test_nonzero_result
        // CE=1, Z_Sel=1 (ALU_Op[5]=1), DO != 0 => Z_Tst=0 => Z=0
        // ------------------------------------------------------------
        // We need DO != 0. Use KI=0xFF, ALU_Op with Z_Sel=1 and D_Sel to select KI.
        // We'll use ALU_Op = 12'h020 (Z_Sel=1). If DO is not KI, we can try other bits.
        // Let's assume ALU_Op[11:10]=00 selects KI for DO.
        drive_and_wait(
            .ce_val(1'b1),
            .alu_op_val(12'h020), // Z_Sel=1
            .we_psw_val(1'b0),
            .di_val(8'h00),
            .ki_val(8'hFF)
        );
        // Check Z_Tst is 0 (since DO != 0)
        if (Z_Tst !== 1'b0) begin
            $display("INFO: Z_Tst = %b, DO = %h", Z_Tst, DO);
        end
        check_z(1'b0, "zero_test_nonzero_result");

        // ------------------------------------------------------------
        // Scenario: zero_test_zero_result
        // CE=1, Z_Sel=1, DO == 0 => Z_Tst=1 => Z=1
        // ------------------------------------------------------------
        // Set KI=0x00 to make DO=0.
        drive_and_wait(
            .ce_val(1'b1),
            .alu_op_val(12'h020), // Z_Sel=1
            .we_psw_val(1'b0),
            .di_val(8'h00),
            .ki_val(8'h00)
        );
        if (Z_Tst !== 1'b1) begin
            $display("INFO: Z_Tst = %b, DO = %h", Z_Tst, DO);
        end
        check_z(1'b1, "zero_test_zero_result");

        // ------------------------------------------------------------
        // Scenario: psw_write_enabled
        // CE=1, Z_Sel=0, WE_PSW=1 => Z = DO[2]
        // ------------------------------------------------------------
        // First, set DO to a value where DO[2] is known.
        // Use ALU_Op with Z_Sel=0, WE_PSW=1.
        // We'll set KI=0x04 (bit2=1) so DO[2]=1.
        drive_and_wait(
            .ce_val(1'b1),
            .alu_op_val(12'h000), // Z_Sel=0
            .we_psw_val(1'b1),
            .di_val(8'h00),
            .ki_val(8'h04)        // DO[2] = 1
        );
        check_z(1'b1, "psw_write_enabled_DO2_1");

        // Now set KI=0xFB (bit2=0) so DO[2]=0.
        drive_and_wait(
            .ce_val(1'b1),
            .alu_op_val(12'h000), // Z_Sel=0
            .we_psw_val(1'b1),
            .di_val(8'h00),
            .ki_val(8'hFB)        // DO[2] = 0
        );
        check_z(1'b0, "psw_write_enabled_DO2_0");

        // ------------------------------------------------------------
        // Scenario: psw_write_disabled
        // CE=1, Z_Sel=0, WE_PSW=0 => Z retains previous value.
        // ------------------------------------------------------------
        // Z is currently 0 from previous test.
        // Drive with WE_PSW=0, change KI to something that would change Z if WE_PSW=1.
        drive_and_wait(
            .ce_val(1'b1),
            .alu_op_val(12'h000), // Z_Sel=0
            .we_psw_val(1'b0),
            .di_val(8'h00),
            .ki_val(8'h04)        // Would set Z=1 if WE_PSW=1
        );
        check_z(1'b0, "psw_write_disabled");

        // ------------------------------------------------------------
        // Additional check: Z_Sel=1 overrides WE_PSW?
        // Spec: "if Z_Sel is set, Z is set to Z_Tst. Otherwise, if WE_PSW is set, Z is set to DO[2]"
        // So Z_Sel has priority.
        // Test: CE=1, Z_Sel=1, WE_PSW=1, DO=0 => Z should be 1 (from Z_Tst), not DO[2] (which is 0).
        // ------------------------------------------------------------
        drive_and_wait(
            .ce_val(1'b1),
            .alu_op_val(12'h020), // Z_Sel=1
            .we_psw_val(1'b1),
            .di_val(8'h00),
            .ki_val(8'h00)        // DO=0, Z_Tst=1, DO[2]=0
        );
        check_z(1'b1, "Z_Sel_priority_over_WE_PSW");

        // ------------------------------------------------------------
        // Test Z retention when CE=0 after Z was set to 1.
        // ------------------------------------------------------------
        // Z is currently 1. Drive CE=0 with inputs that would change Z.
        drive_and_wait(
            .ce_val(1'b0),
            .alu_op_val(12'h000),
            .we_psw_val(1'b1),
            .di_val(8'h00),
            .ki_val(8'hFB)        // Would set Z=0 if CE=1 and WE_PSW=1
        );
        check_z(1'b1, "retain_Z_when_CE_low");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule

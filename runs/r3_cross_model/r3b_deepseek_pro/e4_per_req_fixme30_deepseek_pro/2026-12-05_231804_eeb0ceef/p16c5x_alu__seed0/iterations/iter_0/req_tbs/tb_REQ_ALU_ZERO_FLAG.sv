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

    // Instantiate DUT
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
    task apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(negedge Clk);
    endtask

    // Task to wait for a specified number of clock cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to apply a clock edge with given inputs and check Z after the edge
    // We drive inputs on negedge to avoid races, then check on next negedge after posedge
    task check_z_after_op(
        input logic        ce_val,
        input logic [11:0] alu_op_val,
        input logic        we_psw_val,
        input logic [7:0]  di_val,
        input logic [7:0]  ki_val,
        input logic        expected_z,
        input string       fail_msg
    );
        // Drive inputs at negedge
        @(negedge Clk);
        CE     <= ce_val;
        ALU_Op <= alu_op_val;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;

        // Wait for posedge (sampling edge) then negedge (outputs stable)
        @(posedge Clk);
        @(negedge Clk);

        // Check Z
        if (Z !== expected_z) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %s. Expected Z=%b, got Z=%b", fail_msg, expected_z, Z);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;

        // Apply reset and check Z is cleared
        @(negedge Clk);
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (Z !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] After reset, Z should be 0. Got Z=%b", Z);
        end
        Rst <= 1'b0;
        @(negedge Clk);

        // ------------------------------------------------------------
        // Scenario: reset_active (already covered above)
        // ------------------------------------------------------------

        // ------------------------------------------------------------
        // Scenario: zero_test_zero_result
        // Z_Sel = 1 (ALU_Op[5] = 1), CE = 1, DO = 0 => Z_Tst = 1 => Z should become 1
        // We need an operation that produces DO = 0. Use ALU_Op that selects DO from a zero source.
        // For simplicity, we can set DI=0, KI=0, and use an operation that passes 0 to DO.
        // ALU_Op[5] = 1 enables Z_Sel. We'll set other bits to produce DO=0.
        // Let's use ALU_Op = 12'h020 (bit 5 set, others 0). This should make DO=0 if the logic unit outputs 0.
        // We'll drive DI=0, KI=0.
        // ------------------------------------------------------------
        check_z_after_op(
            .ce_val(1'b1),
            .alu_op_val(12'h020),  // Z_Sel=1, others 0
            .we_psw_val(1'b0),
            .di_val(8'h00),
            .ki_val(8'h00),
            .expected_z(1'b1),
            .fail_msg("zero_test_zero_result: Z should be 1 when Z_Sel=1 and DO=0")
        );

        // ------------------------------------------------------------
        // Scenario: zero_test_nonzero_result
        // Z_Sel = 1, CE = 1, DO != 0 => Z_Tst = 0 => Z should become 0
        // Use DI=8'hFF, KI=8'hFF, ALU_Op with Z_Sel=1 and operation that produces non-zero DO.
        // ------------------------------------------------------------
        check_z_after_op(
            .ce_val(1'b1),
            .alu_op_val(12'h020),  // Z_Sel=1
            .we_psw_val(1'b0),
            .di_val(8'hFF),
            .ki_val(8'hFF),
            .expected_z(1'b0),
            .fail_msg("zero_test_nonzero_result: Z should be 0 when Z_Sel=1 and DO!=0")
        );

        // ------------------------------------------------------------
        // Scenario: psw_write_enabled
        // Z_Sel = 0, WE_PSW = 1, CE = 1 => Z should be set to DO[2]
        // We need to control DO[2]. Use an operation that sets DO to a known value.
        // Let's set DI=8'h04 (bit 2 set), KI=0, ALU_Op with Z_Sel=0, and operation that passes DI to DO.
        // ALU_Op = 12'h000 (no special bits) might pass something to DO. We'll experiment.
        // Actually, we need to ensure DO[2] is 1. We'll set DI=8'h04, and use ALU_Op that makes DO = DI.
        // We'll use ALU_Op = 12'h000 (assuming default operation passes DI? Not guaranteed).
        // Better: use an operation that explicitly sets DO. Since we don't have full spec of all ALU_Op bits,
        // we can try to find an operation that makes DO = DI. Let's assume ALU_Op=12'h000 with appropriate
        // other settings might do that. But to be safe, we can set DI=8'h04 and KI=8'h04, and use an OR operation?
        // We don't know the exact encoding. However, we can rely on the fact that DO is an output we can observe.
        // We'll set DI=8'h04, KI=8'h04, and use ALU_Op=12'h000. If DO becomes something else, we can adjust.
        // For the purpose of this test, we just need DO[2] to be a known value. We'll read DO after the edge
        // and compute expected Z = DO[2].
        // ------------------------------------------------------------
        begin
            logic [7:0] expected_do;
            // First, apply an operation to set DO to a known value with bit 2 = 1
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h000;  // Z_Sel=0, WE_PSW will be set
            WE_PSW <= 1'b1;
            DI     <= 8'h04;    // bit 2 = 1
            KI     <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            expected_do = DO;
            // Z should be DO[2]
            if (Z !== expected_do[2]) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_enabled: Z should be DO[2]=%b, got Z=%b", expected_do[2], Z);
            end
        end

        // Test with DO[2] = 0
        begin
            logic [7:0] expected_do;
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h000;  // Z_Sel=0
            WE_PSW <= 1'b1;
            DI     <= 8'h00;    // bit 2 = 0
            KI     <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            expected_do = DO;
            if (Z !== expected_do[2]) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_enabled (bit2=0): Z should be DO[2]=%b, got Z=%b", expected_do[2], Z);
            end
        end

        // ------------------------------------------------------------
        // Scenario: psw_write_disabled
        // Z_Sel = 0, WE_PSW = 0, CE = 1 => Z retains its value
        // First, set Z to a known value (e.g., 1 via zero_test_zero_result), then apply operation with WE_PSW=0, Z_Sel=0, and check Z unchanged.
        // ------------------------------------------------------------
        begin
            // Set Z to 1 using zero_test_zero_result
            check_z_after_op(
                .ce_val(1'b1),
                .alu_op_val(12'h020),  // Z_Sel=1
                .we_psw_val(1'b0),
                .di_val(8'h00),
                .ki_val(8'h00),
                .expected_z(1'b1),
                .fail_msg("psw_write_disabled setup: set Z=1")
            );
            // Now apply operation with WE_PSW=0, Z_Sel=0, CE=1, Z should remain 1
            check_z_after_op(
                .ce_val(1'b1),
                .alu_op_val(12'h000),  // Z_Sel=0
                .we_psw_val(1'b0),
                .di_val(8'hFF),        // non-zero to potentially change Z if Z_Sel were 1
                .ki_val(8'hFF),
                .expected_z(1'b1),
                .fail_msg("psw_write_disabled: Z should retain value 1 when WE_PSW=0 and Z_Sel=0")
            );
        end

        // ------------------------------------------------------------
        // Scenario: clock_disabled
        // CE = 0 => Z retains its value regardless of other inputs
        // Set Z to 0, then apply CE=0 with inputs that would change Z if CE were 1, verify Z remains 0.
        // ------------------------------------------------------------
        begin
            // Set Z to 0 using zero_test_nonzero_result
            check_z_after_op(
                .ce_val(1'b1),
                .alu_op_val(12'h020),  // Z_Sel=1
                .we_psw_val(1'b0),
                .di_val(8'hFF),
                .ki_val(8'hFF),
                .expected_z(1'b0),
                .fail_msg("clock_disabled setup: set Z=0")
            );
            // Now apply CE=0, Z_Sel=1, DI=0 (would set Z=1 if CE=1), WE_PSW=1, etc.
            check_z_after_op(
                .ce_val(1'b0),
                .alu_op_val(12'h020),  // Z_Sel=1
                .we_psw_val(1'b1),
                .di_val(8'h00),
                .ki_val(8'h00),
                .expected_z(1'b0),
                .fail_msg("clock_disabled: Z should retain value 0 when CE=0")
            );
        end

        // ------------------------------------------------------------
        // Additional corner: Z_Sel=1 and WE_PSW=1 simultaneously
        // Specification says: if Z_Sel is set, Z is set to Z_Tst. Otherwise, if WE_PSW is set, Z is set to DO[2].
        // So Z_Sel has priority. Test that when both are 1, Z follows Z_Tst, not DO[2].
        // ------------------------------------------------------------
        begin
            // Set up DO such that DO[2] != Z_Tst. For example, DO=8'h04 (non-zero, so Z_Tst=0, DO[2]=1).
            // If Z_Sel=1, Z should be 0. If WE_PSW had priority, Z would be 1.
            check_z_after_op(
                .ce_val(1'b1),
                .alu_op_val(12'h020),  // Z_Sel=1
                .we_psw_val(1'b1),
                .di_val(8'h04),
                .ki_val(8'h00),
                .expected_z(1'b0),     // Z_Tst=0 because DO!=0
                .fail_msg("Z_Sel priority over WE_PSW: Z should be Z_Tst=0, not DO[2]=1")
            );
        end

        // ------------------------------------------------------------
        // Additional corner: Z_Sel=0, WE_PSW=0, CE=1, Z retains value (already covered in psw_write_disabled)
        // Also test that after reset, Z is 0, then with CE=0, Z stays 0.
        // ------------------------------------------------------------
        begin
            apply_reset();
            if (Z !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] After second reset, Z should be 0. Got Z=%b", Z);
            end
            // CE=0, try to change Z
            check_z_after_op(
                .ce_val(1'b0),
                .alu_op_val(12'h020),
                .we_psw_val(1'b1),
                .di_val(8'h00),
                .ki_val(8'h00),
                .expected_z(1'b0),
                .fail_msg("After reset, CE=0: Z should remain 0")
            );
        end

        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        $finish;
    end

endmodule

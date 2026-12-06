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
    task apply_reset;
        begin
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
        end
    endtask

    // Task to apply a clock edge with given inputs and check Z after the edge
    // We drive inputs on negedge to avoid races, then check on next negedge after posedge
    task check_z_after_op;
        input        ce_val;
        input [11:0] alu_op_val;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input        expected_z;
        input [1023:0] fail_msg;
        begin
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
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %0s. Expected Z=%b, got Z=%b", fail_msg, expected_z, Z);
            end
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
        // ------------------------------------------------------------
        check_z_after_op(
            1'b1,           // ce_val
            12'h020,        // alu_op_val (Z_Sel=1)
            1'b0,           // we_psw_val
            8'h00,          // di_val
            8'h00,          // ki_val
            1'b1,           // expected_z
            "zero_test_zero_result: Z should be 1 when Z_Sel=1 and DO=0"
        );

        // ------------------------------------------------------------
        // Scenario: zero_test_nonzero_result
        // Z_Sel = 1, CE = 1, DO != 0 => Z_Tst = 0 => Z should become 0
        // ------------------------------------------------------------
        check_z_after_op(
            1'b1,           // ce_val
            12'h020,        // alu_op_val (Z_Sel=1)
            1'b0,           // we_psw_val
            8'hFF,          // di_val
            8'hFF,          // ki_val
            1'b0,           // expected_z
            "zero_test_nonzero_result: Z should be 0 when Z_Sel=1 and DO!=0"
        );

        // ------------------------------------------------------------
        // Scenario: psw_write_enabled
        // Z_Sel = 0, WE_PSW = 1, CE = 1 => Z should be set to DO[2]
        // Test with DO[2] = 1
        // ------------------------------------------------------------
        begin
            reg [7:0] expected_do;
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h000;  // Z_Sel=0
            WE_PSW <= 1'b1;
            DI     <= 8'h04;    // bit 2 = 1
            KI     <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            expected_do = DO;
            if (Z !== expected_do[2]) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_enabled: Z should be DO[2]=%b, got Z=%b", expected_do[2], Z);
            end
        end

        // Test with DO[2] = 0
        begin
            reg [7:0] expected_do;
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
        // ------------------------------------------------------------
        begin
            // Set Z to 1 using zero_test_zero_result
            check_z_after_op(
                1'b1,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b0,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b1,           // expected_z
                "psw_write_disabled setup: set Z=1"
            );
            // Now apply operation with WE_PSW=0, Z_Sel=0, CE=1, Z should remain 1
            check_z_after_op(
                1'b1,           // ce_val
                12'h000,        // alu_op_val (Z_Sel=0)
                1'b0,           // we_psw_val
                8'hFF,          // di_val
                8'hFF,          // ki_val
                1'b1,           // expected_z
                "psw_write_disabled: Z should retain value 1 when WE_PSW=0 and Z_Sel=0"
            );
        end

        // ------------------------------------------------------------
        // Scenario: clock_disabled
        // CE = 0 => Z retains its value regardless of other inputs
        // ------------------------------------------------------------
        begin
            // Set Z to 0 using zero_test_nonzero_result
            check_z_after_op(
                1'b1,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b0,           // we_psw_val
                8'hFF,          // di_val
                8'hFF,          // ki_val
                1'b0,           // expected_z
                "clock_disabled setup: set Z=0"
            );
            // Now apply CE=0, Z_Sel=1, DI=0 (would set Z=1 if CE=1), WE_PSW=1
            check_z_after_op(
                1'b0,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b1,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b0,           // expected_z
                "clock_disabled: Z should retain value 0 when CE=0"
            );
        end

        // ------------------------------------------------------------
        // Additional corner: Z_Sel=1 and WE_PSW=1 simultaneously
        // Z_Sel has priority over WE_PSW
        // ------------------------------------------------------------
        begin
            // DO=8'h04 (non-zero, so Z_Tst=0, DO[2]=1)
            // If Z_Sel=1, Z should be 0 (Z_Tst). If WE_PSW had priority, Z would be 1.
            check_z_after_op(
                1'b1,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b1,           // we_psw_val
                8'h04,          // di_val
                8'h00,          // ki_val
                1'b0,           // expected_z (Z_Tst=0 because DO!=0)
                "Z_Sel priority over WE_PSW: Z should be Z_Tst=0, not DO[2]=1"
            );
        end

        // ------------------------------------------------------------
        // Additional corner: After reset, CE=0, Z stays 0
        // ------------------------------------------------------------
        begin
            apply_reset;
            if (Z !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] After second reset, Z should be 0. Got Z=%b", Z);
            end
            // CE=0, try to change Z
            check_z_after_op(
                1'b0,           // ce_val
                12'h020,        // alu_op_val
                1'b1,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b0,           // expected_z
                "After reset, CE=0: Z should remain 0"
            );
        end

        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        $finish;
    end

endmodule

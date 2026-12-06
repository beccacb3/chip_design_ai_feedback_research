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

    // Task to apply reset and verify Z cleared
    task apply_reset;
        begin
            @(negedge Clk);
            Rst <= 1'b1;
            CE  <= 1'b0;
            WE_PSW <= 1'b0;
            ALU_Op <= 12'h000;
            DI  <= 8'h00;
            KI  <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            if (Z !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] After reset, Z should be 0. Got Z=%b", Z);
            end
            Rst <= 1'b0;
            @(negedge Clk);
        end
    endtask

    // Task to drive inputs on negedge, wait for posedge, then check Z
    // Also captures DO value for verification
    task drive_and_check_z;
        input        ce_val;
        input [11:0] alu_op_val;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input        expected_z;
        input [1023:0] fail_msg;
        reg [7:0] captured_do;
        begin
            // Drive inputs at negedge to avoid races
            @(negedge Clk);
            CE     <= ce_val;
            ALU_Op <= alu_op_val;
            WE_PSW <= we_psw_val;
            DI     <= di_val;
            KI     <= ki_val;

            // Wait for posedge (sampling edge) then negedge (outputs stable)
            @(posedge Clk);
            @(negedge Clk);

            // Capture DO for diagnostic purposes
            captured_do = DO;

            // Check Z
            if (Z !== expected_z) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %0s. Expected Z=%b, got Z=%b (DO=%h, Z_Tst=%b)",
                       fail_msg, expected_z, Z, captured_do, Z_Tst);
            end
        end
    endtask

    // Task to drive inputs and check Z with DO verification
    // Used when we need to ensure DO has a specific property (zero/non-zero)
    task drive_and_check_z_with_do_verify;
        input        ce_val;
        input [11:0] alu_op_val;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input        expected_z;
        input        expect_do_zero;  // 1 if we expect DO==0, 0 if DO!=0
        input [1023:0] fail_msg;
        reg [7:0] captured_do;
        begin
            // Drive inputs at negedge to avoid races
            @(negedge Clk);
            CE     <= ce_val;
            ALU_Op <= alu_op_val;
            WE_PSW <= we_psw_val;
            DI     <= di_val;
            KI     <= ki_val;

            // Wait for posedge (sampling edge) then negedge (outputs stable)
            @(posedge Clk);
            @(negedge Clk);

            captured_do = DO;

            // Verify DO is as expected
            if (expect_do_zero && (captured_do !== 8'h00)) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %0s. Expected DO=0 but got DO=%h", fail_msg, captured_do);
            end
            if (!expect_do_zero && (captured_do === 8'h00)) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %0s. Expected DO!=0 but got DO=0", fail_msg);
            end

            // Check Z
            if (Z !== expected_z) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %0s. Expected Z=%b, got Z=%b (DO=%h, Z_Tst=%b)",
                       fail_msg, expected_z, Z, captured_do, Z_Tst);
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

        // Apply initial reset
        @(negedge Clk);
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (Z !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] After initial reset, Z should be 0. Got Z=%b", Z);
        end
        Rst <= 1'b0;
        @(negedge Clk);

        // ============================================================
        // Scenario: reset_active
        // On reset, Z is cleared to 0
        // ============================================================
        // Already verified above during initial reset.
        // Verify again with a second reset to ensure consistent behavior
        apply_reset;

        // ============================================================
        // Scenario: zero_test_zero_result
        // Z_Sel = 1 (ALU_Op[5] = 1), CE = 1, DO = 0 => Z_Tst = 1 => Z = 1
        // Use ALU_Op=12'h020 (Z_Sel=1) with operands that produce DO=0
        // XOR of identical values produces 0: DI=8'h55, KI=8'h55
        // The ALU_Op encoding 12'h020 selects an operation; we need to find
        // operands that yield DO=0. We'll try multiple approaches.
        // ============================================================
        // First, let's use a known approach: set W to a value, then use
        // an operation that produces zero. We'll use DI and KI such that
        // the ALU computes zero.
        // Since we don't know the exact ALU_Op encoding, we'll try
        // DI=0, KI=0 which should produce DO=0 for most operations.
        drive_and_check_z_with_do_verify(
            1'b1,           // ce_val
            12'h020,        // alu_op_val (Z_Sel=1)
            1'b0,           // we_psw_val
            8'h00,          // di_val
            8'h00,          // ki_val
            1'b1,           // expected_z (Z_Tst=1 because DO=0)
            1'b1,           // expect_do_zero
            "zero_test_zero_result: Z should be 1 when Z_Sel=1 and DO=0"
        );

        // ============================================================
        // Scenario: zero_test_nonzero_result
        // Z_Sel = 1, CE = 1, DO != 0 => Z_Tst = 0 => Z = 0
        // Need to find operands that produce non-zero DO with ALU_Op[5]=1
        // Try DI=8'hFF, KI=8'h00 with ALU_Op=12'h020
        // If that produces DO=0, we'll try other combinations
        // ============================================================
        // Strategy: Try multiple operand pairs until we find one that
        // produces non-zero DO. We'll use a loop with different values.
        begin
            reg [7:0] test_di, test_ki;
            reg       found_nonzero;
            reg [7:0] captured_do;
            integer   i;

            found_nonzero = 1'b0;

            // Try several operand combinations
            for (i = 0; i < 8; i = i + 1) begin
                test_di = 8'h01 << i;
                test_ki = 8'h00;

                @(negedge Clk);
                CE     <= 1'b1;
                ALU_Op <= 12'h020;  // Z_Sel=1
                WE_PSW <= 1'b0;
                DI     <= test_di;
                KI     <= test_ki;

                @(posedge Clk);
                @(negedge Clk);

                captured_do = DO;

                if (captured_do !== 8'h00) begin
                    found_nonzero = 1'b1;
                    // Now check Z
                    if (Z !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] zero_test_nonzero_result: Z should be 0 when Z_Sel=1 and DO!=0. Expected Z=0, got Z=%b (DO=%h, Z_Tst=%b, DI=%h, KI=%h)",
                               Z, captured_do, Z_Tst, test_di, test_ki);
                    end
                    // Break out of loop
                    i = 8;
                end
            end

            if (!found_nonzero) begin
                // If we couldn't find non-zero DO with simple shifts,
                // try with KI non-zero
                for (i = 0; i < 8; i = i + 1) begin
                    test_di = 8'h00;
                    test_ki = 8'h01 << i;

                    @(negedge Clk);
                    CE     <= 1'b1;
                    ALU_Op <= 12'h020;  // Z_Sel=1
                    WE_PSW <= 1'b0;
                    DI     <= test_di;
                    KI     <= test_ki;

                    @(posedge Clk);
                    @(negedge Clk);

                    captured_do = DO;

                    if (captured_do !== 8'h00) begin
                        found_nonzero = 1'b1;
                        if (Z !== 1'b0) begin
                            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] zero_test_nonzero_result: Z should be 0 when Z_Sel=1 and DO!=0. Expected Z=0, got Z=%b (DO=%h, Z_Tst=%b, DI=%h, KI=%h)",
                                   Z, captured_do, Z_Tst, test_di, test_ki);
                        end
                        i = 8;
                    end
                end
            end

            if (!found_nonzero) begin
                // Try with both non-zero
                for (i = 0; i < 8; i = i + 1) begin
                    test_di = 8'h01 << i;
                    test_ki = 8'h02 << i;

                    @(negedge Clk);
                    CE     <= 1'b1;
                    ALU_Op <= 12'h020;  // Z_Sel=1
                    WE_PSW <= 1'b0;
                    DI     <= test_di;
                    KI     <= test_ki;

                    @(posedge Clk);
                    @(negedge Clk);

                    captured_do = DO;

                    if (captured_do !== 8'h00) begin
                        found_nonzero = 1'b1;
                        if (Z !== 1'b0) begin
                            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] zero_test_nonzero_result: Z should be 0 when Z_Sel=1 and DO!=0. Expected Z=0, got Z=%b (DO=%h, Z_Tst=%b, DI=%h, KI=%h)",
                                   Z, captured_do, Z_Tst, test_di, test_ki);
                        end
                        i = 8;
                    end
                end
            end

            if (!found_nonzero) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Could not find operands that produce non-zero DO with ALU_Op=12'h020");
            end
        end

        // ============================================================
        // Scenario: psw_write_enabled
        // Z_Sel = 0, WE_PSW = 1, CE = 1 => Z = DO[2]
        // Test with DO[2] = 1
        // ============================================================
        begin
            reg [7:0] captured_do;
            // Use ALU_Op=12'h000 (Z_Sel=0), WE_PSW=1, DI=8'h04 (bit 2 = 1)
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h000;  // Z_Sel=0
            WE_PSW <= 1'b1;
            DI     <= 8'h04;    // bit 2 = 1
            KI     <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            captured_do = DO;
            if (Z !== captured_do[2]) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_enabled (bit2=1): Z should be DO[2]=%b, got Z=%b (DO=%h)",
                       captured_do[2], Z, captured_do);
            end
        end

        // Test with DO[2] = 0
        begin
            reg [7:0] captured_do;
            // Use DI=8'h00 (bit 2 = 0)
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h000;  // Z_Sel=0
            WE_PSW <= 1'b1;
            DI     <= 8'h00;    // bit 2 = 0
            KI     <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            captured_do = DO;
            if (Z !== captured_do[2]) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] psw_write_enabled (bit2=0): Z should be DO[2]=%b, got Z=%b (DO=%h)",
                       captured_do[2], Z, captured_do);
            end
        end

        // ============================================================
        // Scenario: psw_write_disabled
        // Z_Sel = 0, WE_PSW = 0, CE = 1 => Z retains its value
        // ============================================================
        begin
            // First, set Z to 1 using zero_test_zero_result
            drive_and_check_z_with_do_verify(
                1'b1,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b0,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b1,           // expected_z
                1'b1,           // expect_do_zero
                "psw_write_disabled setup: set Z=1"
            );

            // Now apply operation with WE_PSW=0, Z_Sel=0, CE=1
            // Z should remain 1 regardless of DO
            drive_and_check_z(
                1'b1,           // ce_val
                12'h000,        // alu_op_val (Z_Sel=0)
                1'b0,           // we_psw_val
                8'hFF,          // di_val
                8'hFF,          // ki_val
                1'b1,           // expected_z (retains 1)
                "psw_write_disabled: Z should retain value 1 when WE_PSW=0 and Z_Sel=0"
            );
        end

        // ============================================================
        // Scenario: clock_disabled
        // CE = 0 => Z retains its value regardless of other inputs
        // ============================================================
        begin
            // First, set Z to 0 using zero_test_nonzero_result
            // We already know from earlier test that some operands produce non-zero DO
            // Let's use the same approach: find non-zero DO operands
            reg [7:0] test_di, test_ki;
            reg [7:0] captured_do;
            reg       found_nonzero;
            integer   i;

            found_nonzero = 1'b0;

            // Try to set Z=0 by finding non-zero DO with Z_Sel=1
            for (i = 0; i < 8; i = i + 1) begin
                test_di = 8'h01 << i;
                test_ki = 8'h00;

                @(negedge Clk);
                CE     <= 1'b1;
                ALU_Op <= 12'h020;  // Z_Sel=1
                WE_PSW <= 1'b0;
                DI     <= test_di;
                KI     <= test_ki;

                @(posedge Clk);
                @(negedge Clk);

                captured_do = DO;

                if (captured_do !== 8'h00) begin
                    found_nonzero = 1'b1;
                    if (Z !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] clock_disabled setup: Expected Z=0, got Z=%b (DO=%h)",
                               Z, captured_do);
                    end
                    i = 8;
                end
            end

            if (!found_nonzero) begin
                // Try with KI non-zero
                for (i = 0; i < 8; i = i + 1) begin
                    test_di = 8'h00;
                    test_ki = 8'h01 << i;

                    @(negedge Clk);
                    CE     <= 1'b1;
                    ALU_Op <= 12'h020;
                    WE_PSW <= 1'b0;
                    DI     <= test_di;
                    KI     <= test_ki;

                    @(posedge Clk);
                    @(negedge Clk);

                    captured_do = DO;

                    if (captured_do !== 8'h00) begin
                        found_nonzero = 1'b1;
                        if (Z !== 1'b0) begin
                            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] clock_disabled setup: Expected Z=0, got Z=%b (DO=%h)",
                                   Z, captured_do);
                        end
                        i = 8;
                    end
                end
            end

            if (!found_nonzero) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] clock_disabled setup: Could not set Z=0");
            end

            // Now apply CE=0, Z_Sel=1, DI=0 (would set Z=1 if CE=1), WE_PSW=1
            // Z should remain 0
            drive_and_check_z(
                1'b0,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b1,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b0,           // expected_z (retains 0)
                "clock_disabled: Z should retain value 0 when CE=0"
            );
        end

        // ============================================================
        // Additional corner: Z_Sel=1 and WE_PSW=1 simultaneously
        // Z_Sel has priority over WE_PSW per specification
        // ============================================================
        begin
            reg [7:0] test_di, test_ki;
            reg [7:0] captured_do;
            reg       found_nonzero;
            integer   i;

            // We need DO != 0 (so Z_Tst=0) but DO[2] could be 1
            // If Z_Sel=1, Z should be Z_Tst=0 (not DO[2])
            // Find operands that produce non-zero DO with ALU_Op=12'h020
            found_nonzero = 1'b0;

            for (i = 0; i < 8; i = i + 1) begin
                test_di = 8'h01 << i;
                test_ki = 8'h00;

                @(negedge Clk);
                CE     <= 1'b1;
                ALU_Op <= 12'h020;  // Z_Sel=1
                WE_PSW <= 1'b1;     // WE_PSW also set
                DI     <= test_di;
                KI     <= test_ki;

                @(posedge Clk);
                @(negedge Clk);

                captured_do = DO;

                if (captured_do !== 8'h00) begin
                    found_nonzero = 1'b1;
                    // Z should be 0 because Z_Tst=0 (DO!=0), even if DO[2]=1
                    if (Z !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Sel priority over WE_PSW: Z should be Z_Tst=0, not DO[2]=%b. Got Z=%b (DO=%h, Z_Tst=%b)",
                               captured_do[2], Z, captured_do, Z_Tst);
                    end
                    i = 8;
                end
            end

            if (!found_nonzero) begin
                // Try with KI non-zero
                for (i = 0; i < 8; i = i + 1) begin
                    test_di = 8'h00;
                    test_ki = 8'h01 << i;

                    @(negedge Clk);
                    CE     <= 1'b1;
                    ALU_Op <= 12'h020;
                    WE_PSW <= 1'b1;
                    DI     <= test_di;
                    KI     <= test_ki;

                    @(posedge Clk);
                    @(negedge Clk);

                    captured_do = DO;

                    if (captured_do !== 8'h00) begin
                        found_nonzero = 1'b1;
                        if (Z !== 1'b0) begin
                            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Sel priority over WE_PSW: Z should be Z_Tst=0, not DO[2]=%b. Got Z=%b (DO=%h, Z_Tst=%b)",
                                   captured_do[2], Z, captured_do, Z_Tst);
                        end
                        i = 8;
                    end
                end
            end

            if (!found_nonzero) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z_Sel priority test: Could not find non-zero DO operands");
            end
        end

        // ============================================================
        // Additional corner: After reset, CE=0, Z stays 0
        // ============================================================
        begin
            apply_reset;
            // CE=0, try to change Z via Z_Sel and WE_PSW
            drive_and_check_z(
                1'b0,           // ce_val
                12'h020,        // alu_op_val (Z_Sel=1)
                1'b1,           // we_psw_val
                8'h00,          // di_val
                8'h00,          // ki_val
                1'b0,           // expected_z (retains 0)
                "After reset, CE=0: Z should remain 0"
            );
        end

        // ============================================================
        // Additional corner: Z retains value when CE=1, Z_Sel=0, WE_PSW=0
        // after being set to 0
        // ============================================================
        begin
            // Set Z=0 first
            apply_reset;
            // Now CE=1, Z_Sel=0, WE_PSW=0, Z should stay 0
            drive_and_check_z(
                1'b1,           // ce_val
                12'h000,        // alu_op_val (Z_Sel=0)
                1'b0,           // we_psw_val
                8'hFF,          // di_val
                8'hFF,          // ki_val
                1'b0,           // expected_z
                "Z retain 0: CE=1, Z_Sel=0, WE_PSW=0"
            );
        end

        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        $finish;
    end

endmodule

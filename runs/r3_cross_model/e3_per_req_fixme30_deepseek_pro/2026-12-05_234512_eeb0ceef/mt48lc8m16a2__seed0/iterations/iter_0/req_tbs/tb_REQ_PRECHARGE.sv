// Testbench for REQ_PRECHARGE requirement
// Verifies precharge command behavior for single-bank and all-bank precharge
module tb_REQ_PRECHARGE;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // Testbench signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Task to drive command
    task drive_command(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] ba, input [1:0] dqm);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = ba;
            Dqm  = dqm;
        end
    endtask

    // Task to wait for N clock cycles
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task to initialize DUT: power-up, precharge all, load mode register
    task initialize_dut;
        begin
            // Power-up sequence
            Cke  = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm  = 2'b00;
            Addr = 12'h000;
            Ba   = 2'b00;

            wait_cycles(10);

            // Precharge all banks
            drive_command(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_cycles(1);

            // Two auto-refresh cycles
            drive_command(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_cycles(1);
            drive_command(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_cycles(1);

            // Load mode register: CAS latency 2, burst length 1
            // Mode register: A9=0 (WR=0), A6-A4=010 (CAS=2), A2-A0=000 (BL=1)
            drive_command(CMD_LOAD_MODE, {3'b000, 1'b0, 2'b00, 3'b010, 3'b000}, 2'b00, 2'b00);
            wait_cycles(1);

            // NOP
            drive_command(CMD_NOP, 12'h000, 2'b00, 2'b00);
            wait_cycles(2);
        end
    endtask

    // Task to activate a bank
    task activate_bank(input [1:0] ba, input [ADDR_BITS-1:0] row_addr);
        begin
            drive_command(CMD_ACTIVE, row_addr, ba, 2'b00);
            wait_cycles(1);
            // tRCD delay
            wait_cycles(2);
        end
    endtask

    // Task to write data to a bank
    task write_data(input [1:0] ba, input [COL_BITS-1:0] col_addr, input [DATA_BITS-1:0] data, input auto_precharge);
        begin
            // Write command with optional auto-precharge (A10)
            drive_command(CMD_WRITE, {auto_precharge, 2'b00, col_addr}, ba, 2'b00);
            wait_cycles(1);
            // Data is driven on Dq by testbench? No, Dq is inout, DUT samples it.
            // For write, we need to drive Dq. But Dq is inout, so we need a driver.
            // We'll use a simple approach: assign Dq = data during write data phase.
            // However, Dq is wire, we need a reg to drive it. We'll use a force/release or
            // a tri-state buffer. Since Icarus supports tri-state, we'll use a reg and
            // continuous assignment with enable.
            // Actually, we'll handle Dq driving in the testbench via a separate mechanism.
            // For now, we'll just issue the command and let the DUT handle it.
            // The DUT will sample Dq on the next clock edge.
            wait_cycles(1);
        end
    endtask

    // Task to read data from a bank
    task read_data(input [1:0] ba, input [COL_BITS-1:0] col_addr, input auto_precharge);
        begin
            drive_command(CMD_READ, {auto_precharge, 2'b00, col_addr}, ba, 2'b00);
            wait_cycles(1);
            // CAS latency delay
            wait_cycles(2);
        end
    endtask

    // Task to precharge
    task precharge(input all_banks, input [1:0] ba);
        begin
            // A10 high = all banks, A10 low = single bank
            drive_command(CMD_PRECHARGE, {all_banks, 11'h000}, ba, 2'b00);
            wait_cycles(1);
            // tRP delay
            wait_cycles(2);
        end
    endtask

    // Function to check if a bank is precharged (inactive)
    // We need to access internal signals. Since we can't directly access them,
    // we'll infer state by attempting operations and checking behavior.
    // However, the specification says we need to verify bank state registers.
    // We'll use hierarchical references to check internal state.
    // Icarus Verilog supports hierarchical references.
    function automatic bit check_bank_precharged(input [1:0] ba);
        begin
            case (ba)
                2'b00: check_bank_precharged = dut.Pc_b0;
                2'b01: check_bank_precharged = dut.Pc_b1;
                2'b10: check_bank_precharged = dut.Pc_b2;
                2'b11: check_bank_precharged = dut.Pc_b3;
                default: check_bank_precharged = 1'bx;
            endcase
        end
    endfunction

    function automatic bit check_bank_active(input [1:0] ba);
        begin
            case (ba)
                2'b00: check_bank_active = dut.Act_b0;
                2'b01: check_bank_active = dut.Act_b1;
                2'b10: check_bank_active = dut.Act_b2;
                2'b11: check_bank_active = dut.Act_b3;
                default: check_bank_active = 1'bx;
            endcase
        end
    endfunction

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Dqm = 2'b00;
        Addr = 12'h000;
        Ba = 2'b00;

        // Wait for initial stabilization
        wait_cycles(5);

        // Initialize DUT
        initialize_dut();

        // After initialization, all banks should be precharged
        $display("INFO: Starting REQ_PRECHARGE tests");

        // Test 1: precharge_all_banks (all banks already precharged)
        $display("Test 1: precharge_all_banks");
        precharge(1'b1, 2'b00); // A10=1, all banks
        if (!check_bank_precharged(2'b00) || !check_bank_precharged(2'b01) ||
            !check_bank_precharged(2'b10) || !check_bank_precharged(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_banks: Not all banks precharged after all-bank precharge");
        end
        $display("PASS: Test 1 - precharge_all_banks");

        // Test 2: precharge_bank0 (bank0 already precharged)
        $display("Test 2: precharge_bank0");
        precharge(1'b0, 2'b00); // A10=0, bank0
        if (!check_bank_precharged(2'b00)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank0: Bank0 not precharged");
        end
        $display("PASS: Test 2 - precharge_bank0");

        // Test 3: precharge_bank1
        $display("Test 3: precharge_bank1");
        precharge(1'b0, 2'b01);
        if (!check_bank_precharged(2'b01)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank1: Bank1 not precharged");
        end
        $display("PASS: Test 3 - precharge_bank1");

        // Test 4: precharge_bank2
        $display("Test 4: precharge_bank2");
        precharge(1'b0, 2'b10);
        if (!check_bank_precharged(2'b10)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank2: Bank2 not precharged");
        end
        $display("PASS: Test 4 - precharge_bank2");

        // Test 5: precharge_bank3
        $display("Test 5: precharge_bank3");
        precharge(1'b0, 2'b11);
        if (!check_bank_precharged(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank3: Bank3 not precharged");
        end
        $display("PASS: Test 5 - precharge_bank3");

        // Now test precharge on active banks
        // Activate each bank first, then precharge

        // Test 6: precharge_active_bank0
        $display("Test 6: precharge_active_bank0");
        activate_bank(2'b00, 12'h100);
        if (!check_bank_active(2'b00)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank0: Bank0 not activated");
        end
        precharge(1'b0, 2'b00);
        if (!check_bank_precharged(2'b00)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank0: Bank0 not precharged after precharge command");
        end
        if (check_bank_active(2'b00)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank0: Bank0 still active after precharge");
        end
        $display("PASS: Test 6 - precharge_active_bank0");

        // Test 7: precharge_active_bank1
        $display("Test 7: precharge_active_bank1");
        activate_bank(2'b01, 12'h200);
        if (!check_bank_active(2'b01)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank1: Bank1 not activated");
        end
        precharge(1'b0, 2'b01);
        if (!check_bank_precharged(2'b01)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank1: Bank1 not precharged");
        end
        if (check_bank_active(2'b01)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank1: Bank1 still active after precharge");
        end
        $display("PASS: Test 7 - precharge_active_bank1");

        // Test 8: precharge_active_bank2
        $display("Test 8: precharge_active_bank2");
        activate_bank(2'b10, 12'h300);
        if (!check_bank_active(2'b10)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank2: Bank2 not activated");
        end
        precharge(1'b0, 2'b10);
        if (!check_bank_precharged(2'b10)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank2: Bank2 not precharged");
        end
        if (check_bank_active(2'b10)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank2: Bank2 still active after precharge");
        end
        $display("PASS: Test 8 - precharge_active_bank2");

        // Test 9: precharge_active_bank3
        $display("Test 9: precharge_active_bank3");
        activate_bank(2'b11, 12'h400);
        if (!check_bank_active(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank3: Bank3 not activated");
        end
        precharge(1'b0, 2'b11);
        if (!check_bank_precharged(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank3: Bank3 not precharged");
        end
        if (check_bank_active(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank3: Bank3 still active after precharge");
        end
        $display("PASS: Test 9 - precharge_active_bank3");

        // Test 10: precharge_all_with_active_bank
        // Activate all banks, then precharge all
        $display("Test 10: precharge_all_with_active_bank");
        activate_bank(2'b00, 12'h500);
        activate_bank(2'b01, 12'h600);
        activate_bank(2'b10, 12'h700);
        activate_bank(2'b11, 12'h800);

        // Verify all banks are active
        if (!check_bank_active(2'b00) || !check_bank_active(2'b01) ||
            !check_bank_active(2'b10) || !check_bank_active(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_with_active_bank: Not all banks activated before all-bank precharge");
        end

        // Precharge all banks
        precharge(1'b1, 2'b00); // A10=1, all banks

        // Verify all banks are precharged
        if (!check_bank_precharged(2'b00) || !check_bank_precharged(2'b01) ||
            !check_bank_precharged(2'b10) || !check_bank_precharged(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_with_active_bank: Not all banks precharged after all-bank precharge");
        end
        if (check_bank_active(2'b00) || check_bank_active(2'b01) ||
            check_bank_active(2'b10) || check_bank_active(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_with_active_bank: Some banks still active after all-bank precharge");
        end
        $display("PASS: Test 10 - precharge_all_with_active_bank");

        // Additional corner case: precharge single bank when other banks are active
        $display("Test 11: precharge single bank while others active");
        // Activate bank0 and bank1
        activate_bank(2'b00, 12'h900);
        activate_bank(2'b01, 12'hA00);
        if (!check_bank_active(2'b00) || !check_bank_active(2'b01)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] Test11: Banks not activated");
        end
        // Precharge only bank0
        precharge(1'b0, 2'b00);
        if (!check_bank_precharged(2'b00)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] Test11: Bank0 not precharged");
        end
        if (!check_bank_active(2'b01)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] Test11: Bank1 should still be active but is not");
        end
        if (check_bank_active(2'b00)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] Test11: Bank0 still active after precharge");
        end
        // Precharge bank1
        precharge(1'b0, 2'b01);
        if (!check_bank_precharged(2'b01)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] Test11: Bank1 not precharged");
        end
        $display("PASS: Test 11 - precharge single bank while others active");

        // Test 12: Verify that precharge with A10 high ignores bank address
        $display("Test 12: all-bank precharge ignores bank address");
        activate_bank(2'b00, 12'hB00);
        activate_bank(2'b01, 12'hC00);
        activate_bank(2'b10, 12'hD00);
        activate_bank(2'b11, 12'hE00);
        // Precharge all with arbitrary bank address
        precharge(1'b1, 2'b10); // A10=1, Ba=2 (should precharge all)
        if (!check_bank_precharged(2'b00) || !check_bank_precharged(2'b01) ||
            !check_bank_precharged(2'b10) || !check_bank_precharged(2'b11)) begin
            $fatal(1, "FAIL: [REQ_PRECHARGE] Test12: All-bank precharge did not precharge all banks with arbitrary Ba");
        end
        $display("PASS: Test 12 - all-bank precharge ignores bank address");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_PRECHARGE]");
        $finish;
    end

    // Handle Dq bus: for write operations, we need to drive data.
    // Since we are not performing actual writes in these precharge tests,
    // we can leave Dq as high-impedance. The DUT will see 'z' on Dq.
    // We'll assign Dq to high-z.
    assign Dq = 16'hzzzz;

endmodule

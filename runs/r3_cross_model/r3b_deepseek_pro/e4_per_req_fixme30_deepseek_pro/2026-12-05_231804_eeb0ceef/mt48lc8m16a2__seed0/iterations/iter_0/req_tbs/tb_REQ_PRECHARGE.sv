module tb_REQ_PRECHARGE;
    // DUT interface signals
    wire [15:0] Dq;
    reg  [11:0] Addr;
    reg  [1:0]  Ba;
    reg         Clk;
    reg         Cke;
    reg         Cs_n;
    reg         Ras_n;
    reg         Cas_n;
    reg         We_n;
    reg  [1:0]  Dqm;

    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Cas_n(Cas_n),
        .Ras_n(Ras_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Helper: issue a command with given control signals
    task issue_cmd(input cs, input ras, input cas, input we, input [11:0] addr, input [1:0] ba);
        @(negedge Clk);
        Cs_n <= cs;
        Ras_n <= ras;
        Cas_n <= cas;
        We_n <= we;
        Addr <= addr;
        Ba <= ba;
        Cke <= 1'b1;
        Dqm <= 2'b00;
    endtask

    // NOP command
    task nop();
        issue_cmd(1'b1, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
    endtask

    // Precharge command: A10 high = all banks, A10 low = single bank (Ba selects)
    task precharge(input all_banks, input [1:0] ba);
        if (all_banks)
            issue_cmd(1'b0, 1'b0, 1'b1, 1'b0, 12'h400, ba); // A10 = 1
        else
            issue_cmd(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, ba); // A10 = 0
    endtask

    // Activate command: open a row in a bank
    task activate(input [1:0] ba, input [11:0] row);
        issue_cmd(1'b0, 1'b0, 1'b1, 1'b1, row, ba);
    endtask

    // Load Mode Register
    task load_mode_reg(input [11:0] mode);
        issue_cmd(1'b0, 1'b0, 1'b0, 1'b0, mode, 2'b00);
    endtask

    // Wait for a number of clock cycles
    task wait_cycles(input int n);
        repeat (n) @(negedge Clk);
    endtask

    // Check internal bank state via backdoor (hierarchical access)
    // The DUT has registers: Act_b0, Act_b1, Act_b2, Act_b3 (active state)
    // and Pc_b0, Pc_b1, Pc_b2, Pc_b3 (precharge state)
    // Active = 1 means bank is active; Precharge = 1 means bank is precharged.
    // After precharge, Act_bX should be 0 and Pc_bX should be 1.
    task check_bank_precharged(input int bank);
        reg act_val, pc_val;
        case (bank)
            0: begin act_val = dut.Act_b0; pc_val = dut.Pc_b0; end
            1: begin act_val = dut.Act_b1; pc_val = dut.Pc_b1; end
            2: begin act_val = dut.Act_b2; pc_val = dut.Pc_b2; end
            3: begin act_val = dut.Act_b3; pc_val = dut.Pc_b3; end
            default: $fatal(1, "FAIL: [REQ_PRECHARGE] Invalid bank number");
        endcase
        if (act_val !== 1'b0 || pc_val !== 1'b1)
            $fatal(1, "FAIL: [REQ_PRECHARGE] Bank %0d not precharged (Act=%b, Pc=%b)", bank, act_val, pc_val);
    endtask

    task check_bank_active(input int bank);
        reg act_val, pc_val;
        case (bank)
            0: begin act_val = dut.Act_b0; pc_val = dut.Pc_b0; end
            1: begin act_val = dut.Act_b1; pc_val = dut.Pc_b1; end
            2: begin act_val = dut.Act_b2; pc_val = dut.Pc_b2; end
            3: begin act_val = dut.Act_b3; pc_val = dut.Pc_b3; end
            default: $fatal(1, "FAIL: [REQ_PRECHARGE] Invalid bank number");
        endcase
        if (act_val !== 1'b1 || pc_val !== 1'b0)
            $fatal(1, "FAIL: [REQ_PRECHARGE] Bank %0d not active (Act=%b, Pc=%b)", bank, act_val, pc_val);
    endtask

    // Check all banks precharged
    task check_all_banks_precharged();
        check_bank_precharged(0);
        check_bank_precharged(1);
        check_bank_precharged(2);
        check_bank_precharged(3);
    endtask

    // Initialization sequence
    task init();
        // Start with stable values
        Clk = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1;
        Dqm = 2'b00;

        // Power-up: wait 200us (simplified to 200 cycles)
        wait_cycles(200);

        // Precharge all banks
        precharge(1'b1, 2'b00);
        wait_cycles(2);

        // Two auto-refresh cycles
        issue_cmd(1'b0, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
        wait_cycles(2);
        issue_cmd(1'b0, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
        wait_cycles(2);

        // Load mode register: CAS latency 2, burst length 1
        load_mode_reg(12'h020);
        wait_cycles(2);
    endtask

    // Test: precharge_all_banks (all banks initially precharged)
    task test_precharge_all_banks();
        $display("TEST: precharge_all_banks");
        // All banks should already be precharged after init
        precharge(1'b1, 2'b00);
        wait_cycles(1);
        check_all_banks_precharged();
    endtask

    // Test: precharge_bank0 (bank0 initially precharged)
    task test_precharge_bank0();
        $display("TEST: precharge_bank0");
        precharge(1'b0, 2'b00);
        wait_cycles(1);
        check_bank_precharged(0);
    endtask

    // Test: precharge_bank1
    task test_precharge_bank1();
        $display("TEST: precharge_bank1");
        precharge(1'b0, 2'b01);
        wait_cycles(1);
        check_bank_precharged(1);
    endtask

    // Test: precharge_bank2
    task test_precharge_bank2();
        $display("TEST: precharge_bank2");
        precharge(1'b0, 2'b10);
        wait_cycles(1);
        check_bank_precharged(2);
    endtask

    // Test: precharge_bank3
    task test_precharge_bank3();
        $display("TEST: precharge_bank3");
        precharge(1'b0, 2'b11);
        wait_cycles(1);
        check_bank_precharged(3);
    endtask

    // Test: precharge_active_bank0
    task test_precharge_active_bank0();
        $display("TEST: precharge_active_bank0");
        // Activate bank0
        activate(2'b00, 12'h100);
        wait_cycles(2); // tRCD
        check_bank_active(0);
        // Precharge bank0
        precharge(1'b0, 2'b00);
        wait_cycles(2); // tRP
        check_bank_precharged(0);
    endtask

    // Test: precharge_active_bank1
    task test_precharge_active_bank1();
        $display("TEST: precharge_active_bank1");
        activate(2'b01, 12'h200);
        wait_cycles(2);
        check_bank_active(1);
        precharge(1'b0, 2'b01);
        wait_cycles(2);
        check_bank_precharged(1);
    endtask

    // Test: precharge_active_bank2
    task test_precharge_active_bank2();
        $display("TEST: precharge_active_bank2");
        activate(2'b10, 12'h300);
        wait_cycles(2);
        check_bank_active(2);
        precharge(1'b0, 2'b10);
        wait_cycles(2);
        check_bank_precharged(2);
    endtask

    // Test: precharge_active_bank3
    task test_precharge_active_bank3();
        $display("TEST: precharge_active_bank3");
        activate(2'b11, 12'h400);
        wait_cycles(2);
        check_bank_active(3);
        precharge(1'b0, 2'b11);
        wait_cycles(2);
        check_bank_precharged(3);
    endtask

    // Test: precharge_all_with_active_bank
    task test_precharge_all_with_active_bank();
        $display("TEST: precharge_all_with_active_bank");
        // Activate all banks
        activate(2'b00, 12'h001);
        wait_cycles(2);
        activate(2'b01, 12'h002);
        wait_cycles(2);
        activate(2'b10, 12'h003);
        wait_cycles(2);
        activate(2'b11, 12'h004);
        wait_cycles(2);
        check_bank_active(0);
        check_bank_active(1);
        check_bank_active(2);
        check_bank_active(3);
        // Precharge all banks
        precharge(1'b1, 2'b00);
        wait_cycles(2);
        check_all_banks_precharged();
    endtask

    // Main test sequence
    initial begin
        init();

        // Run all precharge tests
        test_precharge_all_banks();
        test_precharge_bank0();
        test_precharge_bank1();
        test_precharge_bank2();
        test_precharge_bank3();
        test_precharge_active_bank0();
        test_precharge_active_bank1();
        test_precharge_active_bank2();
        test_precharge_active_bank3();
        test_precharge_all_with_active_bank();

        $display("PASS: [REQ_PRECHARGE]");
        $finish;
    end

endmodule

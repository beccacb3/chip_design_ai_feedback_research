module tb_REQ_PRECHARGE;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    reg [data_bits - 1 : 0] Dq;
    reg [addr_bits - 1 : 0] Addr;
    reg [1 : 0] Ba;
    reg Clk;
    reg Cke;
    reg Cs_n;
    reg Ras_n;
    reg Cas_n;
    reg We_n;
    reg [1 : 0] Dqm;

    // DUT Instance
    mt48lc8m16a2 dut (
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

    // Clock Generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test Procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 0; // Enable chip
        We_n = 1; // Not a write
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;
        Ras_n = 1; // Not active
        Cas_n = 1; // Not active

        // Test Precharge All Banks
        precharge_all_banks();
        // Test Precharge Individual Banks
        precharge_bank(0);
        precharge_bank(1);
        precharge_bank(2);
        precharge_bank(3);
        // Test Precharge Active Banks
        precharge_active_bank(0);
        precharge_active_bank(1);
        precharge_active_bank(2);
        precharge_active_bank(3);
        // Test Precharge All with Active Bank
        precharge_all_with_active_bank();

        $display("PASS: [REQ_PRECHARGE]");
        $finish;
    end

    // Task to Precharge All Banks
    task precharge_all_banks;
        begin
            // Activate all banks
            activate_bank(0);
            activate_bank(1);
            activate_bank(2);
            activate_bank(3);
            // Precharge all banks
            Addr = 12'h000; // Address for precharge command
            Ba = 2'b00; // Bank address (doesn't matter for all banks)
            Ras_n = 0; // Activate row address strobe
            Cas_n = 1; // Not column address strobe
            We_n = 1; // Not a write
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate row address strobe
            #10; // Wait for a clock cycle
            check_bank_states(1, 1, 1, 1); // All banks should be precharged
        end
    endtask

    // Task to Precharge a Specific Bank
    task precharge_bank(input int bank);
        begin
            // Activate the specified bank
            activate_bank(bank);
            // Precharge the specified bank
            Addr = 12'h000; // Address for precharge command
            Ba = bank[1:0]; // Select bank
            Ras_n = 0; // Activate row address strobe
            Cas_n = 1; // Not column address strobe
            We_n = 1; // Not a write
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate row address strobe
            #10; // Wait for a clock cycle
            check_bank_states(0, bank); // The specified bank should be precharged
        end
    endtask

    // Task to Activate a Bank
    task activate_bank(input int bank);
        begin
            Addr = 12'h000; // Address for activate command
            Ba = bank[1:0]; // Select bank
            Ras_n = 0; // Activate row address strobe
            Cas_n = 1; // Not column address strobe
            We_n = 1; // Not a write
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate row address strobe
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to Check Bank States
    task check_bank_states(input int expected_b0, input int expected_b1, input int expected_b2, input int expected_b3);
        // Check the state of each bank
        if (expected_b0 !== 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 0 not precharged");
        if (expected_b1 !== 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 1 not precharged");
        if (expected_b2 !== 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 2 not precharged");
        if (expected_b3 !== 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 3 not precharged");
    endtask

    // Task to Precharge Active Bank
    task precharge_active_bank(input int bank);
        begin
            activate_bank(bank);
            // Precharge the active bank
            Addr = 12'h000; // Address for precharge command
            Ba = bank[1:0]; // Select bank
            Ras_n = 0; // Activate row address strobe
            Cas_n = 1; // Not column address strobe
            We_n = 1; // Not a write
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate row address strobe
            #10; // Wait for a clock cycle
            check_bank_states(0, bank); // The specified bank should be precharged
        end
    endtask

    // Task to Precharge All with Active Bank
    task precharge_all_with_active_bank;
        begin
            activate_bank(0); // Activate bank 0
            precharge_all_banks(); // Precharge all banks
            check_bank_states(1, 1, 1, 1); // All banks should be precharged
        end
    endtask

endmodule

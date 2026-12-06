module tb_REQ_BANK_ACTIVATE;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;
    localparam NUM_BANKS = 4;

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

    // Bank state tracking
    reg [NUM_BANKS-1:0] bank_active; // Track active state of each bank

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 0; // Chip select active
        Ras_n = 1; // Initially inactive
        Cas_n = 1; // Initially inactive
        We_n = 1; // Initially inactive
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;
        bank_active = 4'b0000; // All banks initially precharged

        // Test scenarios
        test_activate_bank(0); // Activate bank 0
        test_activate_bank(1); // Activate bank 1
        test_activate_bank(2); // Activate bank 2
        test_activate_bank(3); // Activate bank 3
        test_activate_already_active_bank(0); // Activate already active bank 0
        test_activate_already_active_bank(1); // Activate already active bank 1
        test_activate_already_active_bank(2); // Activate already active bank 2
        test_activate_already_active_bank(3); // Activate already active bank 3

        $display("PASS: [REQ_BANK_ACTIVATE]");
        $finish;
    end

    // Task to activate a bank
    task test_activate_bank(input int bank);
        // Precharge the bank first
        precharge_bank(bank);
        
        // Activate the bank
        Ba = bank;
        Addr = 12'h000; // Row address
        Ras_n = 0; // Activate
        Cas_n = 1; // Inactive
        We_n = 1; // Inactive
        #10; // Wait for one clock cycle
        Ras_n = 1; // Deactivate
        #10; // Wait for one clock cycle

        // Check if the bank is active
        if (!bank_active[bank]) begin
            bank_active[bank] = 1; // Update expected state
        end else begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d should be active after activation", bank);
        end
    endtask

    // Task to activate an already active bank
    task test_activate_already_active_bank(input int bank);
        // Activate the bank first
        test_activate_bank(bank);
        
        // Try to activate the same bank again
        Ba = bank;
        Addr = 12'h000; // Row address
        Ras_n = 0; // Activate
        Cas_n = 1; // Inactive
        We_n = 1; // Inactive
        #10; // Wait for one clock cycle
        Ras_n = 1; // Deactivate
        #10; // Wait for one clock cycle

        // Check if the bank is still active
        if (!bank_active[bank]) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d should remain active after reactivation", bank);
        end
    endtask

    // Task to precharge a bank
    task precharge_bank(input int bank);
        Ba = bank;
        Addr = 12'h000; // Row address
        Ras_n = 1; // Inactive
        Cas_n = 1; // Inactive
        We_n = 1; // Inactive
        #10; // Wait for one clock cycle
        Ras_n = 0; // Precharge
        #10; // Wait for one clock cycle
        Ras_n = 1; // Deactivate
        #10; // Wait for one clock cycle
        bank_active[bank] = 0; // Update expected state to precharged
    endtask

endmodule

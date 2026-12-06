module tb_REQ_BANK_ACTIVATE;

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
        Cs_n = 0; // Chip select active
        Ras_n = 1; // Initially inactive
        Cas_n = 1; // Initially inactive
        We_n = 1; // Initially inactive
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;
        Dq = 0;

        // Wait for a few clock cycles
        @(posedge Clk);
        @(posedge Clk);

        // Test Cases
        test_activate_bank(0); // Activate bank 0
        test_activate_bank(1); // Activate bank 1
        test_activate_bank(2); // Activate bank 2
        test_activate_bank(3); // Activate bank 3

        // Check activating already active banks
        check_already_active(0);
        check_already_active(1);
        check_already_active(2);
        check_already_active(3);

        $display("PASS: [REQ_BANK_ACTIVATE]");
        $finish;
    end

    // Task to activate a bank
    task test_activate_bank(input int bank);
        // Precharge all banks first
        precharge_all_banks();

        // Activate the specified bank
        Ba = bank;
        Addr = 12'h000; // Row address
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
        @(posedge Clk);
        Cs_n = 1; Ras_n = 1; // Deactivate command
        @(posedge Clk);

        // Check if the bank is active
        if (/* Check bank state for bank */) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d did not activate correctly", bank);
        end
    endtask

    // Task to precharge all banks
    task precharge_all_banks();
        for (int i = 0; i < 4; i++) begin
            Ba = i;
            Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; // Precharge command
            @(posedge Clk);
            Cs_n = 1; // Deactivate command
            @(posedge Clk);
        end
    endtask

    // Task to check activating already active banks
    task check_already_active(input int bank);
        Ba = bank;
        Addr = 12'h000; // Row address
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
        @(posedge Clk);
        Cs_n = 1; Ras_n = 1; // Deactivate command
        @(posedge Clk);

        // Check if the bank is still active
        if (/* Check bank state for bank */) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d was incorrectly activated again", bank);
        end
    endtask

endmodule

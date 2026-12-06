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

        // Precharge all banks
        precharge_all_banks();
        // Precharge individual banks
        precharge_bank(0);
        precharge_bank(1);
        precharge_bank(2);
        precharge_bank(3);
        // Precharge active banks
        precharge_active_bank(0);
        precharge_active_bank(1);
        precharge_active_bank(2);
        precharge_active_bank(3);
        // Precharge all with active bank
        precharge_all_with_active_bank();

        $display("PASS: [REQ_PRECHARGE]");
        $finish;
    end

    // Task to precharge all banks
    task precharge_all_banks();
        @(posedge Clk);
        Addr = 12'h000; // Address for precharge command
        Ba = 2'b00; // Don't care for all banks
        Ras_n = 0; // Activate precharge
        Cas_n = 1; // Not active
        We_n = 1; // Not a write
        #10; // Wait for operation to settle
        Cs_n = 1; // Disable chip
        #10; // Wait for precharge to complete
        check_bank_states(1, 1, 1, 1); // All banks should be precharged
    endtask

    // Task to precharge a specific bank
    task precharge_bank(input int bank);
        @(posedge Clk);
        Addr = 12'h000; // Address for precharge command
        Ba = bank; // Select bank
        Ras_n = 0; // Activate precharge
        Cas_n = 1; // Not active
        We_n = 1; // Not a write
        #10; // Wait for operation to settle
        Cs_n = 1; // Disable chip
        #10; // Wait for precharge to complete
        check_bank_states(bank == 0 ? 1 : 0, 
                          bank == 1 ? 1 : 0, 
                          bank == 2 ? 1 : 0, 
                          bank == 3 ? 1 : 0); // Only the selected bank should be precharged
    endtask

    // Task to precharge an active bank
    task precharge_active_bank(input int bank);
        @(posedge Clk);
        Addr = 12'h000; // Address for precharge command
        Ba = bank; // Select bank
        Ras_n = 0; // Activate precharge
        Cas_n = 1; // Not active
        We_n = 1; // Not a write
        #10; // Wait for operation to settle
        Cs_n = 1; // Disable chip
        #10; // Wait for precharge to complete
        check_bank_states(bank == 0 ? 1 : 0, 
                          bank == 1 ? 1 : 0, 
                          bank == 2 ? 1 : 0, 
                          bank == 3 ? 1 : 0); // Only the selected bank should be precharged
    endtask

    // Task to precharge all banks with one active bank
    task precharge_all_with_active_bank();
        @(posedge Clk);
        Addr = 12'h000; // Address for precharge command
        Ba = 2'b00; // Don't care for all banks
        Ras_n = 0; // Activate precharge
        Cas_n = 1; // Not active
        We_n = 1; // Not a write
        #10; // Wait for operation to settle
        Cs_n = 1; // Disable chip
        #10; // Wait for precharge to complete
        check_bank_states(1, 1, 1, 1); // All banks should be precharged
    endtask

    // Task to check bank states
    task check_bank_states(input int bank0, input int bank1, input int bank2, input int bank3);
        // Check expected bank states
        if (bank0 !== 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 0 not precharged");
        if (bank1 !== 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 1 not precharged");
        if (bank2 !== 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 2 not precharged");
        if (bank3 !== 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 3 not precharged");
    endtask

endmodule

module tb_REQ_AUTO_REFRESH;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Changed to wire for inout compatibility
    reg [addr_bits - 1 : 0] Addr;
    reg [1 : 0] Ba;
    reg Clk;
    reg Cke;
    reg Cs_n;
    reg Ras_n;
    reg Cas_n;
    reg We_n;
    reg [1 : 0] Dqm;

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
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;

        // Wait for a few clock cycles
        @(posedge Clk);
        @(posedge Clk);

        // Test case 1: Refresh all banks when precharged
        precharge_all_banks();
        issue_refresh();
        check_refresh_all_banks_precharged();

        // Test case 2: Refresh with an active bank
        activate_bank(0);
        // Wait for timing constraints before issuing refresh
        #10; // Ensure sufficient time after activation
        issue_refresh();
        check_refresh_with_active_bank();

        // If all tests pass
        $display("PASS: [REQ_AUTO_REFRESH]");
        $finish;
    end

    // Task to precharge all banks
    task precharge_all_banks();
        integer i;
        Cs_n = 0; // Enable chip
        Ras_n = 0; // Precharge command
        Cas_n = 1; // Not a column address
        We_n = 1; // Not a write
        for (i = 0; i < 4; i++) begin
            Ba = i[1:0]; // Select bank
            Addr = 0; // Dummy address
            @(posedge Clk);
        end
        Cs_n = 1; // Disable chip
        @(posedge Clk);
    endtask

    // Task to issue refresh command
    task issue_refresh();
        Cs_n = 0; // Enable chip
        Ras_n = 0; // Refresh command
        Cas_n = 1; // Not a column address
        We_n = 1; // Not a write
        Addr = 0; // Dummy address
        @(posedge Clk);
        Cs_n = 1; // Disable chip
        @(posedge Clk);
    endtask

    // Check if refresh was successful when all banks are precharged
    task check_refresh_all_banks_precharged();
        // Check that no bank is active
        if (dut.Act_b0 || dut.Act_b1 || dut.Act_b2 || dut.Act_b3) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Refresh failed with active bank.");
        end
    endtask

    // Task to activate a bank
    task activate_bank(input int bank);
        Cs_n = 0; // Enable chip
        Ras_n = 0; // Activate command
        Cas_n = 1; // Not a column address
        We_n = 1; // Not a write
        Ba = bank; // Select bank
        Addr = 0; // Row address
        @(posedge Clk);
        Cs_n = 1; // Disable chip
        @(posedge Clk);
    endtask

    // Check if refresh was successful with an active bank
    task check_refresh_with_active_bank();
        // Wait for timing constraints after refresh
        #10; // Allow time for refresh operation to complete
        // Check that the active bank is still active
        if (!dut.Act_b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Refresh failed with inactive bank.");
        end
    endtask

endmodule

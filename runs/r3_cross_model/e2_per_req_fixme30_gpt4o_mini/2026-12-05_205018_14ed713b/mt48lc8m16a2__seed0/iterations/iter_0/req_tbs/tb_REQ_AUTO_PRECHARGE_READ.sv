module tb_REQ_AUTO_PRECHARGE_READ;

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
        We_n = 1; // Read operation
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;
        Ras_n = 1; // Not active
        Cas_n = 1; // Not active

        // Test Auto Precharge Read for each bank
        test_auto_precharge_read(0);
        test_auto_precharge_read(1);
        test_auto_precharge_read(2);
        test_auto_precharge_read(3);

        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end

    // Task to perform read with auto-precharge
    task test_auto_precharge_read(input int bank);
        reg [data_bits - 1 : 0] expected_data;
        reg [addr_bits - 1 : 0] row_addr;
        reg [addr_bits - 1 : 0] col_addr;

        // Set row and column addresses
        row_addr = bank << (col_bits + 1); // Assuming 1 row per bank for simplicity
        col_addr = 0; // Read from column 0

        // Activate row
        Addr = row_addr;
        Ba = bank;
        Ras_n = 0; // Activate
        Cas_n = 1; // Not active
        We_n = 1; // Not write
        #10; // Wait for activation

        // Check if bank is activated
        if (/* Check bank state for activation */) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d not activated", bank);
        end

        // Issue read command with auto-precharge
        Addr = col_addr;
        Ras_n = 1; // Not active
        Cas_n = 0; // Read command
        We_n = 0; // Read operation
        #10; // Wait for read operation

        // Check read data
        expected_data = /* expected data based on previous writes */;
        if (Dq !== expected_data) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Read data mismatch for bank %0d", bank);
        end

        // Complete read and check auto-precharge
        We_n = 1; // End read
        Cas_n = 1; // Not active
        #10; // Wait for completion

        // Check if bank is precharged
        if (/* Check bank state for precharge */) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d not precharged after read", bank);
        end
    endtask

endmodule

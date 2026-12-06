module tb_REQ_AUTO_PRECHARGE_READ;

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
        Ras_n = 1; // Inactive
        Cas_n = 1; // Inactive

        // Wait for a few clock cycles
        @(posedge Clk);
        @(posedge Clk);

        // Initialize memory by writing to Bank 0
        perform_write(0, 0, 16'hABCD); // Write data to Bank 0

        // Test: Read with auto-precharge for each bank
        for (int bank = 0; bank < 4; bank++) begin
            perform_read_auto_precharge(bank, 0);
        end

        // If all tests pass
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end

    // Task to perform write operation
    task perform_write(input int bank, input int col, input [data_bits - 1 : 0] data);
        Addr = {bank, 1'b0, 1'b0}; // Set row address
        Ras_n = 0; // Activate row
        Cas_n = 1; // Inactive
        We_n = 0; // Write operation
        @(posedge Clk);
        Dqm = 2'b00; // No masking
        @(posedge Clk);
        Dqm = 2'b00; // No masking
        We_n = 1; // Set to read operation
        Ras_n = 1; // Deactivate row
        @(posedge Clk);
        
        // Ensure the write operation is complete
        #10; // Wait for write to settle
    endtask

    // Task to perform read with auto-precharge
    task perform_read_auto_precharge(input int bank, input int col);
        // Activate row
        Addr = {bank, 1'b0, 1'b0}; // Set row address
        Ras_n = 0; // Activate row
        Cas_n = 1; // Inactive
        We_n = 1; // Read operation
        @(posedge Clk);
        Ras_n = 1; // Deactivate row
        @(posedge Clk);

        // Issue read command
        Addr = {bank, col}; // Set column address
        Ba = bank; // Select bank
        Ras_n = 1; // Inactive
        Cas_n = 0; // Activate column
        We_n = 1; // Read operation
        @(posedge Clk);
        Cas_n = 1; // Deactivate column
        @(posedge Clk);

        // Check for auto-precharge
        check_auto_precharge(bank);
    endtask

    // Task to check auto-precharge state
    task check_auto_precharge(input int bank);
        // Wait for the read burst to complete
        #10; // Simulate time for read burst

        // Check if the bank is precharged
        if (bank == 0 && dut.Pc_b0 == 0) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d not precharged after read", bank);
        end
        if (dut.Auto_precharge[bank] != 0) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Auto-precharge flags not cleared for bank %0d", bank);
        end
    endtask

endmodule

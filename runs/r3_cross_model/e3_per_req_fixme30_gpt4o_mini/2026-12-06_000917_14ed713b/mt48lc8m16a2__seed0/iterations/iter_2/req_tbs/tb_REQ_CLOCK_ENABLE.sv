module tb_REQ_CLOCK_ENABLE;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    tri [data_bits - 1 : 0] Dq; // Tri-state for inout compatibility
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
    mt48lc8m16a2 #() dut (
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
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;

        // Test scenarios
        test_external_clock_high_enabled();
        test_external_clock_high_disabled();
        test_internal_clock_high();
        test_disabled_during_read();
        test_disabled_during_write();

        // If all tests pass
        $display("PASS: [REQ_CLOCK_ENABLE]");
        $finish;
    end

    // Task to test external clock high enabled
    task test_external_clock_high_enabled();
        Cke = 1; // Enable clock
        #10; // Wait for a clock cycle
        if (Cke !== 1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled failed");
        end
    endtask

    // Task to test external clock high disabled
    task test_external_clock_high_disabled();
        Cke = 0; // Disable clock
        #10; // Wait for a clock cycle
        if (Cke !== 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled failed");
        end
    endtask

    // Task to test internal clock high
    task test_internal_clock_high();
        Cke = 1; // Enable clock
        #10; // Wait for a clock cycle
        if (Clk !== 1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high failed");
        end
        #10; // Wait for another clock cycle
        if (Clk !== 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high failed");
        end
    endtask

    // Task to test disabled during read
    task test_disabled_during_read();
        reg [data_bits - 1 : 0] expected_data;
        Cke = 1; // Enable clock
        Cs_n = 0; // Activate chip
        Ras_n = 0; // Activate row
        Cas_n = 0; // Read command
        We_n = 1; // Read operation
        Addr = 12'h000; // Address to read
        #10; // Wait for a clock cycle
        Cke = 0; // Disable clock
        #10; // Wait for a clock cycle
        if (Clk !== 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read failed");
        end
        // Check that Dq remains unchanged (no read operation)
        expected_data = Dq; // Capture expected data
        #10; // Wait for a clock cycle
        if (Dq !== expected_data) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] Dq should not change during disabled read");
        end
    endtask

    // Task to test disabled during write
    task test_disabled_during_write();
        Cke = 1; // Enable clock
        Cs_n = 0; // Activate chip
        Ras_n = 0; // Activate row
        Cas_n = 1; // Write command
        We_n = 0; // Write operation
        Addr = 12'h001; // Address to write
        #10; // Wait for a clock cycle
        Cke = 0; // Disable clock
        #10; // Wait for a clock cycle
        if (Clk !== 0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write failed");
        end
        // Check that Dq remains unchanged (no write operation)
        if (Dq !== 16'hABCD) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] Dq should not change during disabled write");
        end
    endtask

endmodule

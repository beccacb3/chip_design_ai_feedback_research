module tb_REQ_DATA_BUS_CONTROL;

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
        Cs_n = 0; // Enable chip
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;

        // Precharge all banks before testing
        precharge_all_banks();

        // Test scenarios
        test_read_output_enabled();
        test_output_disabled_driver_released();
        test_read_unmasked();
        test_read_low_byte_masked();
        test_read_high_byte_masked();
        test_read_both_bytes_masked();

        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end

    // Task to precharge all banks
    task precharge_all_banks();
        integer i;
        for (i = 0; i < 4; i++) begin
            @(posedge Clk);
            Ba = i[1:0]; // Select bank
            Ras_n = 0; // Activate precharge
            Cas_n = 1;
            We_n = 1;
            #10; // Wait for precharge
            Ras_n = 1; // Deactivate Ras
            #10; // Wait for precharge to settle
        end
    endtask

    // Task to perform read operation with output enabled
    task test_read_output_enabled();
        // Activate row
        @(posedge Clk);
        Addr = 12'h000; // Row address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        Cas_n = 1;
        We_n = 1;
        #10; // Wait for activation

        // Write known data to memory for read verification
        @(posedge Clk);
        We_n = 0; // Write command
        Dq = 16'hABCD; // Data to write
        #10; // Wait for write
        We_n = 1; // Deactivate write

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        #10; // Wait for read

        // Check if Dq is driven correctly
        if (Dq !== 16'hABCD) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled: Dq not driven correctly.");
        end
    endtask

    // Task to test output disabled and driver released
    task test_output_disabled_driver_released();
        // Disable output
        @(posedge Clk);
        Dqm = 2'b11; // Mask all
        #10; // Wait for masking

        // Check if Dq is high impedance
        if (Dq !== 16'hZZZZ) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] output_disabled_driver_released: Dq not high impedance.");
        end
    endtask

    // Task to test read unmasked
    task test_read_unmasked();
        // Enable output
        @(posedge Clk);
        Dqm = 2'b00; // No masking
        Addr = 12'h001; // Next address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if Dq is driven correctly
        if (Dq !== 16'hABCD) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_unmasked: Dq not driven correctly.");
        end
    endtask

    // Task to test read with low byte masked
    task test_read_low_byte_masked();
        // Enable output
        @(posedge Clk);
        Dqm = 2'b01; // Mask low byte
        Addr = 12'h002; // Next address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if low byte is masked
        if (Dq[7:0] !== 8'hZZ) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: Low byte not masked.");
        end
    endtask

    // Task to test read with high byte masked
    task test_read_high_byte_masked();
        // Enable output
        @(posedge Clk);
        Dqm = 2'b10; // Mask high byte
        Addr = 12'h003; // Next address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if high byte is masked
        if (Dq[15:8] !== 8'hZZ) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: High byte not masked.");
        end
    endtask

    // Task to test read with both bytes masked
    task test_read_both_bytes_masked();
        // Enable output
        @(posedge Clk);
        Dqm = 2'b11; // Mask both bytes
        Addr = 12'h004; // Next address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if both bytes are masked
        if (Dq !== 16'hZZZZ) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_both_bytes_masked: Both bytes not masked.");
        end
    endtask

endmodule

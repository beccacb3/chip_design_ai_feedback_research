module tb_REQ_BURST_TERMINATE;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq;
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
        Dqm = 2'b00;
        Ba = 2'b00;
        Addr = 0;

        // Initialize Dq to a known state
        @(posedge Clk);
        // Test burst terminate with CAS latency 3
        burst_terminate_cas_latency_3();

        // Test burst terminate with CAS latency 2
        burst_terminate_cas_latency_2();

        // Test terminate active read
        terminate_active_read();

        // Test terminate active write
        terminate_active_write();

        $display("PASS: [REQ_BURST_TERMINATE]");
        $finish;
    end

    // Task for burst terminate with CAS latency 3
    task burst_terminate_cas_latency_3;
        begin
            // Precharge bank before activation
            precharge_bank(2'b00);

            // Activate row
            Addr = 12'h000; // Row address
            Ba = 2'b00; // Bank address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate chip

            // Start burst read
            Addr = 12'h001; // Column address
            Ba = 2'b00; // Bank address
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Wait for CAS latency
            #15; // Wait for CAS latency 3

            // Issue burst terminate command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Check data output enable
            #1; // Wait for output to settle
            if (Dq !== 'bz) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3 failed to disable data output.");
            end
        end
    endtask

    // Task for burst terminate with CAS latency 2
    task burst_terminate_cas_latency_2;
        begin
            // Precharge bank before activation
            precharge_bank(2'b01);

            // Activate row
            Addr = 12'h002; // Row address
            Ba = 2'b01; // Bank address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate chip

            // Start burst read
            Addr = 12'h003; // Column address
            Ba = 2'b01; // Bank address
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Wait for CAS latency
            #10; // Wait for CAS latency 2

            // Issue burst terminate command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Check data output enable
            #1; // Wait for output to settle
            if (Dq !== 'bz) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_2 failed to disable data output.");
            end
        end
    endtask

    // Task for terminate active read
    task terminate_active_read;
        begin
            // Precharge bank before activation
            precharge_bank(2'b10);

            // Activate row
            Addr = 12'h004; // Row address
            Ba = 2'b10; // Bank address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate chip

            // Start burst read
            Addr = 12'h005; // Column address
            Ba = 2'b10; // Bank address
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Issue burst terminate command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Check data output enable
            #1; // Wait for output to settle
            if (Dq !== 'bz) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_read failed to disable data output.");
            end
        end
    endtask

    // Task for terminate active write
    task terminate_active_write;
        begin
            // Precharge bank before activation
            precharge_bank(2'b11);

            // Activate row
            Addr = 12'h006; // Row address
            Ba = 2'b11; // Bank address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate chip

            // Start burst write
            Addr = 12'h007; // Column address
            Ba = 2'b11; // Bank address
            Dqm = 2'b00; // Enable data output
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; // Write command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Issue burst terminate command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Check data output enable
            #1; // Wait for output to settle
            if (Dq !== 'bz) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_write failed to disable data output.");
            end
        end
    endtask

    // Task to precharge a bank
    task precharge_bank(input [1:0] bank);
        begin
            Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; // Precharge command
            Ba = bank; // Select bank
            Addr = 12'h000; // Dummy address for precharge
            @(posedge Clk);
            Cs_n = 1; // Deactivate chip
            #20; // Wait for precharge time (tRP)
        end
    endtask

endmodule

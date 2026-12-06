module tb_REQ_BURST_TERMINATE;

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
        Dqm = 2'b00;
        Ba = 2'b00;
        Addr = 0;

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
            // Activate row
            activate_row(0, 0);
            // Start burst read
            burst_read(0, 0);
            // Issue burst terminate command
            issue_burst_terminate(3);
            // Check data output disable
            check_data_output_disabled();
        end
    endtask

    // Task for burst terminate with CAS latency 2
    task burst_terminate_cas_latency_2;
        begin
            // Activate row
            activate_row(1, 1);
            // Start burst read
            burst_read(1, 1);
            // Issue burst terminate command
            issue_burst_terminate(2);
            // Check data output disable
            check_data_output_disabled();
        end
    endtask

    // Task to terminate active read
    task terminate_active_read;
        begin
            // Activate row
            activate_row(2, 0);
            // Start burst read
            burst_read(2, 0);
            // Issue burst terminate command
            issue_burst_terminate(3);
            // Check data output disable
            check_data_output_disabled();
        end
    endtask

    // Task to terminate active write
    task terminate_active_write;
        begin
            // Activate row
            activate_row(3, 1);
            // Start burst write
            burst_write(3, 1);
            // Issue burst terminate command
            issue_burst_terminate(3);
            // Check data output disable
            check_data_output_disabled();
        end
    endtask

    // Task to activate a row
    task activate_row(input int bank, input int row);
        begin
            Addr = {row, 3'b000}; // Set row address
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate Ras
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to start burst read
    task burst_read(input int bank, input int col);
        begin
            Addr = {col, 3'b000}; // Set column address
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to start burst write
    task burst_write(input int bank, input int col);
        begin
            Addr = {col, 3'b000}; // Set column address
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; // Write command
            Dq = 16'hA5A5; // Sample data
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to issue burst terminate command
    task issue_burst_terminate(input int cas_latency);
        begin
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Deactivate chip select
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to check data output disabled
    task check_data_output_disabled;
        begin
            if (Dq !== 'bz) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after burst terminate.");
            end
        end
    endtask

endmodule

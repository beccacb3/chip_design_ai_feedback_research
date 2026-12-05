module tb_REQ_BURST_OPERATION;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;
    localparam mem_sizes = 2097151;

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
    mt48lc8m16a2 #(.addr_bits(addr_bits), .data_bits(data_bits)) dut (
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

    // Testbench variables
    reg [data_bits - 1 : 0] expected_data;
    integer burst_length;
    integer i;

    // Task to initialize the DUT
    task init_dut();
        begin
            Cke = 1;
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Dqm = 2'b00;
            Addr = 0;
            Ba = 0;
            #10; // Wait for initialization
        end
    endtask

    // Task for burst write operation
    task burst_write(input integer burst_len);
        begin
            for (i = 0; i < burst_len; i++) begin
                Addr = i; // Set column address
                expected_data = i + 1; // Expected data to write
                We_n = 0; // Write enable
                Dqm = 2'b00; // Ensure data is not masked
                #10; // Wait for write
                We_n = 1; // Disable write
                #10; // Wait for next cycle
            end
        end
    endtask

    // Task for burst read operation
    task burst_read(input integer burst_len);
        begin
            for (i = 0; i < burst_len; i++) begin
                Addr = i; // Set column address
                We_n = 1; // Disable write
                #10; // Wait for read
                // Allow time for data to stabilize
                #5; 
                if (Dq !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read data mismatch at address %0d: expected %0d, got %0d", Addr, expected_data, Dq);
                end
                expected_data = expected_data + 1; // Update expected data
                #10; // Wait for next cycle
            end
        end
    endtask

    // Main test sequence
    initial begin
        init_dut();

        // Test sequential burst write
        burst_length = 4;
        burst_write(burst_length);
        
        // Test sequential burst read
        burst_read(burst_length);

        // Test interleaved burst write
        burst_length = 2;
        burst_write(burst_length);
        burst_write(burst_length); // Write again to simulate interleaving

        // Test interleaved burst read
        burst_read(burst_length);
        burst_read(burst_length); // Read again to simulate interleaving

        // Test burst length 1
        burst_length = 1;
        burst_write(burst_length);
        burst_read(burst_length);

        // Test burst length 2
        burst_length = 2;
        burst_write(burst_length);
        burst_read(burst_length);

        // Test burst length 4
        burst_length = 4;
        burst_write(burst_length);
        burst_read(burst_length);

        // Test burst length 8
        burst_length = 8;
        burst_write(burst_length);
        burst_read(burst_length);

        $display("PASS: [REQ_BURST_OPERATION]");
        $finish;
    end

endmodule

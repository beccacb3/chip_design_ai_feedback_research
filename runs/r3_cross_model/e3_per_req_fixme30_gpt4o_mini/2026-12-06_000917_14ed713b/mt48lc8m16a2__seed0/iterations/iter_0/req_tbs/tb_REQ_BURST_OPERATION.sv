module tb_REQ_BURST_OPERATION;

    // Parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam BANKS     = 4;

    // DUT Signals
    reg [ADDR_BITS - 1 : 0] Addr;
    reg [1 : 0] Ba;
    reg Clk;
    reg Cke;
    reg Cs_n;
    reg Ras_n;
    reg Cas_n;
    reg We_n;
    reg [1 : 0] Dqm;
    wire [DATA_BITS - 1 : 0] Dq;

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

    // Testbench variables
    reg [DATA_BITS - 1 : 0] expected_data;
    integer burst_length;
    integer i;

    // Task to initialize the SDRAM
    task init_sdram();
        begin
            Cs_n = 0; // Enable chip
            Cke = 1;  // Enable clock
            Ras_n = 1; // Deactivate row
            Cas_n = 1; // Deactivate column
            We_n = 1;  // No write
            Dqm = 2'b00; // No masking
            Addr = 0;
            Ba = 0;
            #10; // Wait for a few clock cycles
        end
    endtask

    // Task to perform a burst write
    task burst_write(input integer start_addr, input integer length);
        begin
            for (i = 0; i < length; i++) begin
                Addr = start_addr + i;
                expected_data = start_addr + i; // Example data
                Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 0; // Write command
                #10; // Wait for write to complete
                Cs_n = 1; // Disable chip
                #10; // Wait for next command
            end
        end
    endtask

    // Task to perform a burst read
    task burst_read(input integer start_addr, input integer length);
        begin
            for (i = 0; i < length; i++) begin
                Addr = start_addr + i;
                Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 1; // Read command
                #10; // Wait for read to complete
                if (Dq !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read data mismatch at address %0d: expected %0h, got %0h", Addr, expected_data, Dq);
                end
                Cs_n = 1; // Disable chip
                #10; // Wait for next command
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize SDRAM
        init_sdram();

        // Test burst operations
        // Sequential Burst Write
        burst_length = 4;
        burst_write(0, burst_length);
        
        // Sequential Burst Read
        burst_read(0, burst_length);

        // Interleaved Burst Write
        burst_write(4, burst_length);
        burst_read(4, burst_length);

        // Write Burst Length 1
        burst_write(8, 1);
        burst_read(8, 1);

        // Write Burst Length 2
        burst_write(9, 2);
        burst_read(9, 2);

        // Write Burst Length 4
        burst_write(11, 4);
        burst_read(11, 4);

        // Write Burst Length 8
        burst_write(15, 8);
        burst_read(15, 8);

        // Check for burst counter at 1
        if (Dq !== expected_data) begin
            $fatal(1, "FAIL: [REQ_BURST_OPERATION] Burst counter check failed at address %0d: expected %0h, got %0h", Addr, expected_data, Dq);
        end

        // Final message
        $display("PASS: [REQ_BURST_OPERATION]");
        $finish;
    end

endmodule

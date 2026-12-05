module tb_raminfr;

    // Parameters
    localparam addr_width = 4;
    localparam data_width = 8;
    localparam depth = 16;

    // DUT Signals
    reg clk;
    reg we;
    reg [addr_width-1:0] a;
    reg [addr_width-1:0] dpra;
    reg [data_width-1:0] di;
    wire [data_width-1:0] dpo;

    // Instantiate the DUT
    raminfr #(.addr_width(addr_width), .data_width(data_width), .depth(depth)) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Initialize memory
        initialize_memory();

        // Test writing and reading
        test_write_read();
        
        // Test corner cases
        test_corner_cases();

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to initialize memory
    task initialize_memory();
        integer i;
        for (i = 0; i < depth; i++) begin
            @(posedge clk);
            a = i; // Write address
            di = 0; // Initialize with 0
            we = 1; // Enable write
            @(posedge clk);
            we = 0; // Disable write
        end
    endtask

    // Task to perform write and read operations
    task test_write_read();
        integer i;
        reg [data_width-1:0] expected_data;

        // Write data to each address
        for (i = 0; i < depth; i++) begin
            @(posedge clk);
            a = i; // Write address
            di = i * 10; // Data to write
            we = 1; // Enable write
            @(posedge clk);
            we = 0; // Disable write
            @(posedge clk); // Wait for the write to settle

            // Read back the data
            dpra = i; // Read address
            @(posedge clk);
            expected_data = i * 10; // Expected data
            if (dpo !== expected_data) begin
                $fatal(1, "FAIL: Read data mismatch at address %0d. Expected: %0d, Got: %0d", i, expected_data, dpo);
            end
        end
    endtask

    // Task to test corner cases
    task test_corner_cases();
        reg [data_width-1:0] expected_data;

        // Test writing to the same address multiple times
        @(posedge clk);
        a = 0; 
        di = 100; 
        we = 1; 
        @(posedge clk);
        we = 0; 
        @(posedge clk); // Wait for the write to settle

        // Read back the data
        dpra = 0; 
        @(posedge clk);
        expected_data = 100; 
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: Read data mismatch after multiple writes at address 0. Expected: %0d, Got: %0d", expected_data, dpo);
        end

        // Test reading from an uninitialized address
        @(posedge clk);
        dpra = 1; 
        expected_data = 0; // Assuming uninitialized memory returns 0
        @(posedge clk);
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: Read data mismatch from uninitialized address 1. Expected: %0d, Got: %0d", expected_data, dpo);
        end

        // Write to address 1 to ensure it is initialized
        @(posedge clk);
        a = 1; 
        di = 10; 
        we = 1; 
        @(posedge clk);
        we = 0; 
        @(posedge clk); // Wait for the write to settle

        // Read back the data from address 1
        dpra = 1; 
        @(posedge clk);
        expected_data = 10; 
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: Read data mismatch after writing to address 1. Expected: %0d, Got: %0d", expected_data, dpo);
        end

        // Test writing to the last address
        @(posedge clk);
        a = depth - 1; 
        di = 255; 
        we = 1; 
        @(posedge clk);
        we = 0; 
        @(posedge clk); // Wait for the write to settle

        // Read back the data
        dpra = depth - 1; 
        @(posedge clk);
        expected_data = 255; 
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: Read data mismatch at last address %0d. Expected: %0d, Got: %0d", depth - 1, expected_data, dpo);
        end
    endtask

endmodule

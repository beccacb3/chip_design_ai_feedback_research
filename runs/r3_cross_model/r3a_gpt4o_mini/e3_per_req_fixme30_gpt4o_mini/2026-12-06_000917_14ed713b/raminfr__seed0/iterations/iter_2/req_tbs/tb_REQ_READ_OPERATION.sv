module tb_REQ_READ_OPERATION;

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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to write data to RAM
    task write_data(input [addr_width-1:0] address, input [data_width-1:0] data);
        begin
            we = 1;
            a = address;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write
            #1; // Wait for a small time to ensure write completion
        end
    endtask

    // Task to read data from RAM
    task read_data(input [addr_width-1:0] address, input [data_width-1:0] expected_data);
        begin
            dpra = address;
            #1; // Wait for a small time to allow dpo to settle
            if (dpo !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch at address %0d: expected %0h, got %0h", address, expected_data, dpo);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Write some data to RAM
        write_data(4'd0, 8'hAA); // Write 0xAA to address 0
        write_data(4'd1, 8'hBB); // Write 0xBB to address 1
        write_data(4'd2, 8'hCC); // Write 0xCC to address 2
        write_data(4'd15, 8'hFF); // Write 0xFF to address 15

        // Ensure write completion before reading
        @(posedge clk); // Wait for the next clock edge

        // Read back data and check
        read_data(4'd0, 8'hAA); // Read from address 0
        read_data(4'd1, 8'hBB); // Read from address 1
        read_data(4'd2, 8'hCC); // Read from address 2
        read_data(4'd15, 8'hFF); // Read from address 15

        // Read from an address that has not been written to (should be uninitialized)
        read_data(4'd3, 8'h00); // Read from address 3 (expecting 0)

        // Read from the last address
        read_data(4'd15, 8'hFF); // Read from address 15 again

        // If all checks pass
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule

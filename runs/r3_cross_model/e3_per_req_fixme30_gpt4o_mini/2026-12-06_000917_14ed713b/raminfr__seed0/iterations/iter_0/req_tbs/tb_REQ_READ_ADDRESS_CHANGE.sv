module tb_REQ_READ_ADDRESS_CHANGE;

    // Parameters
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;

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
        end
    endtask

    // Task to check read data
    task check_read(input [addr_width-1:0] address, input [data_width-1:0] expected_data);
        begin
            dpra = address; // Set read address
            #1; // Wait for a short time to allow dpo to settle
            if (dpo !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Read data mismatch at address %0h: expected %0h, got %0h", address, expected_data, dpo);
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

        // Write data to different addresses
        write_data(4'b0000, 8'hAA); // Write 0xAA to address 0
        write_data(4'b1111, 8'hBB); // Write 0xBB to address 15

        // Read from the first address before clock edge
        check_read(4'b0000, 8'hAA); // Expect 0xAA from address 0

        // Change read address to last address before clock edge
        check_read(4'b1111, 8'hBB); // Expect 0xBB from address 15

        // Change read address to first address after clock edge
        @(posedge clk); // Wait for clock edge
        check_read(4'b0000, 8'hAA); // Expect 0xAA from address 0

        // Change read address to last address after clock edge
        check_read(4'b1111, 8'hBB); // Expect 0xBB from address 15

        // All checks passed
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end

endmodule

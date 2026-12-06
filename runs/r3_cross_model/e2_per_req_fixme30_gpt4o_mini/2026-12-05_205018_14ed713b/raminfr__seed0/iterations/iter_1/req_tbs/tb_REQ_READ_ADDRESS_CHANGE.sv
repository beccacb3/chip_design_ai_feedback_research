module tb_REQ_READ_ADDRESS_CHANGE;

    // Parameters for the DUT
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;

    // DUT signals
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

    // Task to write data to the RAM
    task write_data(input [addr_width-1:0] address, input [data_width-1:0] data);
        begin
            we = 1;
            a = address;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write
        end
    endtask

    // Task to check the output
    task check_output(input [data_width-1:0] expected_data);
        begin
            if (dpo !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Expected dpo = %0h, got %0h", expected_data, dpo);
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
        write_data(4'b0000, 8'hAA); // Write AA to address 0
        write_data(4'b0001, 8'hBB); // Write BB to address 1
        write_data(4'b0010, 8'hCC); // Write CC to address 2
        write_data(4'b0011, 8'hDD); // Write DD to address 3

        // Read first address before clock edge
        dpra = 4'b0000; // Set read address to 0
        #10; // Wait for a sufficient time to allow dpo to settle
        check_output(8'hAA); // Check if dpo is AA

        // Read last address before clock edge
        dpra = 4'b0011; // Set read address to 3
        #10; // Wait for a sufficient time to allow dpo to settle
        check_output(8'hDD); // Check if dpo is DD

        // Read first address after clock edge
        @(posedge clk); // Wait for clock edge
        dpra = 4'b0000; // Set read address to 0
        #10; // Wait for a sufficient time to allow dpo to settle
        check_output(8'hAA); // Check if dpo is AA

        // Read last address after clock edge
        @(posedge clk); // Wait for clock edge
        dpra = 4'b0011; // Set read address to 3
        #10; // Wait for a sufficient time to allow dpo to settle
        check_output(8'hDD); // Check if dpo is DD

        // If all checks pass
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end

endmodule

module tb_REQ_WRITE_OPERATION;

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

    // Task to perform write operation
    task write_memory(input [addr_width-1:0] address, input [data_width-1:0] data);
        begin
            we = 1; // Enable write
            a = address; // Set address
            di = data; // Set data
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write
            #1; // Small delay to allow memory to settle
        end
    endtask

    // Task to check memory content
    task check_memory(input [addr_width-1:0] address, input [data_width-1:0] expected_data);
        begin
            dpra = address; // Set read address
            #2; // Increased delay to allow read output to settle
            if (dpo !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at address %0h: expected %0h, got %0h", address, expected_data, dpo);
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

        // Test cases
        // 1. Write to first address
        write_memory(4'b0000, 8'hAA); // Write 0xAA to address 0
        check_memory(4'b0000, 8'hAA); // Check if data is written correctly

        // 2. Write to last address
        write_memory(4'b1111, 8'hBB); // Write 0xBB to address 15
        check_memory(4'b1111, 8'hBB); // Check if data is written correctly

        // 3. Write zero data
        write_memory(4'b0010, 8'h00); // Write 0x00 to address 2
        check_memory(4'b0010, 8'h00); // Check if data is written correctly

        // 4. Write non-zero data
        write_memory(4'b0011, 8'hCC); // Write 0xCC to address 3
        check_memory(4'b0011, 8'hCC); // Check if data is written correctly

        // If all checks pass
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule

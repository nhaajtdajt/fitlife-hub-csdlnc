const mau = { Gym: "xanh", Yoga: "la", PT: "do", Spa: "vang", "Vé lượt": "xam", "Sản phẩm": "trang" };
export const TypeBadge = ({ loai }) => (
  <span className="loai">
    <i className={"dia " + mau[loai]} aria-hidden="true" />
    {loai}
  </span>
);
export const TierBadge = ({ hang }) => <span className={"hang " + hang?.toLowerCase()}>{hang}</span>;
